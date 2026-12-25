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
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (lightmap_slot != 0i);
override override_type_3_6: bool = (lightmap_slot != 0i);
override override_type_3_7: bool = (lightmap_slot == 1i);
override override_type_3_8: bool = (lightmap_slot == 2i);
override override_type_3_9: bool = (lightmap_slot == 3i);
@id(10) override acff: i32 = 0i;
override override_type_3_10: bool = (acff == 1i);
override override_type_3_11: bool = (acff == 2i);
override override_type_3_12: bool = (acff == 3i);
override override_type_3_13: bool = (acff == 1i);
override override_type_3_14: bool = (acff == 2i);
override override_type_3_15: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_16: bool = (discard_mode == 1i);
override override_type_3_17: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e168 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e168 + 0.5f));
    let _e173 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e175 = fogType;
    let _e178 = fogType;
    return (((_e173 > 0.5f) && (_e175 >= 1i)) && (_e178 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e168 = wired_advanced_fog_enabled_u0028_();
    if !(_e168) {
        return 0f;
    }
    let _e171 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e171, 0.000001f));
    let _e176 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e176 + 0.5f));
    let _e179 = fogType_1;
    if (_e179 == 1i) {
        let _e183 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e183 <= 0f) {
            return 0f;
        }
        let _e185 = viewDepth;
        let _e188 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e185 / _e188), 0f, 1f);
    }
    let _e193 = unnamed.advancedFogColorDensity[3u];
    let _e195 = viewDepth;
    opticalDepth = (max(_e193, 0f) * _e195);
    let _e197 = fogType_1;
    if (_e197 == 2i) {
        let _e199 = opticalDepth;
        return clamp((1f - exp(-(_e199))), 0f, 1f);
    }
    let _e204 = opticalDepth;
    let _e205 = opticalDepth;
    return clamp((1f - exp(-((_e204 * _e205)))), 0f, 1f);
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

    let _e178 = (*hist)[1u];
    let _e179 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e178 * _e179) - 1f))));
    let _e186 = (*hist)[0u];
    raw = clamp(_e186, 0f, 1f);
    let _e188 = raw;
    let _e189 = raw;
    let _e193 = confidence;
    v = mix(1f, (_e188 * (0.35f + (0.65f * _e189))), _e193);
    let _e195 = (*tint);
    c = clamp(_e195, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e197 = c;
    let _e200 = v;
    let _e202 = c;
    let _e206 = v;
    let _e208 = c;
    let _e212 = v;
    bounce = (((((((((_e197 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e200) - (_e202 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e206) + (_e208 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e212);
    let _e214 = (*baked);
    light = dot(_e214, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e216 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e216)));
    let _e220 = weight;
    let _e222 = v;
    let _e224 = v;
    gain = (1f - (((0.72f * _e220) * _e222) * (1f - _e224)));
    let _e228 = gain;
    let _e229 = bounce;
    let _e230 = v;
    let _e233 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e229, vec3(_e230), vec3<f32>(1f, 1f, 1f)), vec3(_e233)) * _e228);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e168 = (*shell);
    filtered = (1f + ((_e168 - 1f) * 0.35f));
    let _e172 = (*opaque);
    let _e173 = filtered;
    let _e175 = (*opaque);
    let _e176 = filtered;
    return select(_e176, _e175, (_e172 < _e173));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_366_: bool;

    let _e171 = (*receiver);
    let _e172 = (*bias);
    z = (_e171 - _e172);
    let _e174 = (*modelDepth);
    let _e175 = z;
    let _e176 = (_e174 >= _e175);
    phi_366_ = _e176;
    if !(_e176) {
        let _e178 = (*worldDepth);
        let _e179 = (*modelDepth);
        let _e181 = (*worldDepth);
        let _e182 = z;
        phi_366_ = ((_e178 > _e179) && (_e181 < _e182));
    }
    let _e186 = phi_366_;
    if _e186 {
        return 1f;
    }
    let _e187 = (*receiver);
    let _e188 = (*modelDepth);
    gap = ((_e187 - _e188) * 8192f);
    let _e191 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e191)));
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

    let _e201 = (*receiver_1);
    let _e202 = (*bias_1);
    z_1 = (_e201 - _e202);
    let _e204 = (*d00_);
    let _e205 = (*d10_);
    let _e207 = (*d01_);
    let _e208 = (*d11_);
    let _e211 = z_1;
    if (min(min(_e204, _e205), min(_e207, _e208)) >= _e211) {
        return 1f;
    }
    let _e213 = (*worldDepth_1);
    param = _e213;
    let _e214 = (*d00_);
    param_1 = _e214;
    let _e215 = (*receiver_1);
    param_2 = _e215;
    let _e216 = (*bias_1);
    param_3 = _e216;
    let _e217 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e217;
    let _e218 = (*worldDepth_1);
    param_4 = _e218;
    let _e219 = (*d10_);
    param_5 = _e219;
    let _e220 = (*receiver_1);
    param_6 = _e220;
    let _e221 = (*bias_1);
    param_7 = _e221;
    let _e222 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e222;
    let _e223 = (*worldDepth_1);
    param_8 = _e223;
    let _e224 = (*d01_);
    param_9 = _e224;
    let _e225 = (*receiver_1);
    param_10 = _e225;
    let _e226 = (*bias_1);
    param_11 = _e226;
    let _e227 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e227;
    let _e228 = (*worldDepth_1);
    param_12 = _e228;
    let _e229 = (*d11_);
    param_13 = _e229;
    let _e230 = (*receiver_1);
    param_14 = _e230;
    let _e231 = (*bias_1);
    param_15 = _e231;
    let _e232 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e232;
    let _e233 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e233);
    let _e235 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e235);
    let _e237 = a;
    let _e238 = b;
    let _e239 = a;
    let _e241 = (*x);
    row0_ = (_e237 + ((_e238 - _e239) * _e241));
    let _e244 = c_1;
    let _e245 = d;
    let _e246 = c_1;
    let _e248 = (*x);
    row1_ = (_e244 + ((_e245 - _e246) * _e248));
    let _e251 = row0_;
    let _e252 = row1_;
    let _e253 = row0_;
    let _e255 = (*y);
    mean = (_e251 + ((_e252 - _e253) * _e255));
    let _e258 = a;
    let _e259 = a;
    let _e261 = b;
    let _e262 = b;
    let _e264 = a;
    let _e265 = a;
    let _e268 = (*x);
    sq0_ = ((_e258 * _e259) + (((_e261 * _e262) - (_e264 * _e265)) * _e268));
    let _e271 = c_1;
    let _e272 = c_1;
    let _e274 = d;
    let _e275 = d;
    let _e277 = c_1;
    let _e278 = c_1;
    let _e281 = (*x);
    sq1_ = ((_e271 * _e272) + (((_e274 * _e275) - (_e277 * _e278)) * _e281));
    let _e284 = sq0_;
    let _e285 = sq1_;
    let _e286 = sq0_;
    let _e288 = (*y);
    let _e291 = mean;
    let _e292 = mean;
    variance = ((_e284 + ((_e285 - _e286) * _e288)) - (_e291 * _e292));
    let _e295 = mean;
    let _e296 = variance;
    return (_e295 - (1.75f * _e296));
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

    let _e179 = (*q);
    let _e185 = textureLoad(shadowMap, vec2<i32>(_e179.x, _e179.y), i32(_e179.z), 0i);
    let _e186 = (*q);
    let _e187 = (_e186 + vec3<i32>(1i, 0i, 0i));
    let _e193 = textureLoad(shadowMap, vec2<i32>(_e187.x, _e187.y), i32(_e187.z), 0i);
    let _e194 = (*q);
    let _e195 = (_e194 + vec3<i32>(0i, 1i, 0i));
    let _e201 = textureLoad(shadowMap, vec2<i32>(_e195.x, _e195.y), i32(_e195.z), 0i);
    let _e202 = (*q);
    let _e203 = (_e202 + vec3<i32>(1i, 1i, 0i));
    let _e209 = textureLoad(shadowMap, vec2<i32>(_e203.x, _e203.y), i32(_e203.z), 0i);
    let _e210 = (*world);
    param_16 = _e210;
    param_17 = _e185.x;
    param_18 = _e193.x;
    param_19 = _e201.x;
    param_20 = _e209.x;
    let _e216 = (*f)[0u];
    param_21 = _e216;
    let _e218 = (*f)[1u];
    param_22 = _e218;
    let _e219 = (*z_2);
    param_23 = _e219;
    let _e220 = (*bias_2);
    param_24 = _e220;
    let _e221 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e221;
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
        let _e190 = c_2;
        if (_e190 < 3i) {
            let _e192 = c_2;
            let _e195 = unnamed.cascadeMVP[_e192];
            let _e196 = (*worldPos);
            p = (_e195 * vec4<f32>(_e196.x, _e196.y, _e196.z, 1f)).xyz;
            let _e204 = p[0u];
            let _e207 = p[1u];
            let _e210 = (max(abs(_e204), abs(_e207)) >= 0.99f);
            phi_618_ = _e210;
            if !(_e210) {
                let _e213 = p[2u];
                phi_618_ = (_e213 <= 0f);
            }
            let _e216 = phi_618_;
            phi_625_ = _e216;
            if !(_e216) {
                let _e219 = p[2u];
                phi_625_ = (_e219 >= 1f);
            }
            let _e222 = phi_625_;
            if _e222 {
                continue;
            }
            let _e223 = c_2;
            (*outCascade) = _e223;
            let _e224 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e224).y;
            let _e227 = p;
            let _e231 = edge;
            texel = ((_e227.xy + vec2(1f)) * (0.5f * f32(_e231)));
            let _e235 = texel;
            let _e236 = vec2<i32>(_e235);
            let _e237 = c_2;
            let _e240 = vec3<i32>(_e236.x, _e236.y, _e237);
            let _e246 = textureLoad(shadowMap, vec2<i32>(_e240.x, _e240.y), i32(_e240.z), 0i);
            world_1 = _e246.x;
            let _e248 = texel;
            let _e251 = vec2<i32>((_e248 - vec2(0.5f)));
            let _e252 = c_2;
            let _e256 = edge;
            q_1 = (vec3<i32>(_e251.x, _e251.y, _e252) + vec3<i32>(_e256, 0i, 0i));
            let _e259 = texel;
            f_1 = fract((_e259 - vec2(0.5f)));
            let _e263 = c_2;
            let _e264 = c_2;
            bias_3 = ((1.5f + (f32((_e263 * _e264)) * 2f)) / 8192f);
            let _e270 = q_1;
            param_25 = _e270;
            let _e271 = f_1;
            param_26 = _e271;
            let _e272 = world_1;
            param_27 = _e272;
            let _e274 = p[2u];
            param_28 = _e274;
            let _e275 = bias_3;
            param_29 = _e275;
            let _e276 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e276;
            let _e279 = unnamed.cascadeSplits[3u];
            if (_e279 <= 0f) {
                let _e281 = opaque_1;
                return _e281;
            }
            let _e282 = q_1;
            let _e283 = edge;
            param_30 = (_e282 + vec3<i32>(_e283, 0i, 0i));
            let _e286 = f_1;
            param_31 = _e286;
            let _e287 = world_1;
            param_32 = _e287;
            let _e289 = p[2u];
            param_33 = _e289;
            let _e290 = bias_3;
            param_34 = _e290;
            let _e291 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e291;
            let _e292 = opaque_1;
            param_35 = _e292;
            let _e293 = shell_1;
            param_36 = _e293;
            let _e294 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e294;
        } else {
            break;
        }
        continuing {
            let _e295 = c_2;
            c_2 = (_e295 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e171 = (*rgb);
    let _e172 = shadowData_1;
    param_37 = _e172.xyz;
    let _e175 = shadowData_1[3u];
    param_38 = _e175;
    let _e176 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e177 = param_39;
    ignoredCascade = _e177;
    return (_e171 * _e176);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e166 = (*staticLighting);
    return (_e166 > 0i);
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
    let _e173 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e173) {
        let _e175 = (*rgb_1);
        return _e175;
    }
    if override_type_3_ {
        let _e176 = (*rgb_1);
        param_41 = _e176;
        let _e177 = frag_tex_coord0_1;
        param_42 = _e177;
        let _e178 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e178;
    }
    if override_type_3_1 {
        let _e179 = (*rgb_1);
        param_43 = _e179;
        let _e180 = frag_tex_coord1_1;
        param_44 = _e180;
        let _e181 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e181;
    }
    if override_type_3_2 {
        let _e182 = (*rgb_1);
        param_45 = _e182;
        let _e183 = frag_tex_coord2_1;
        param_46 = _e183;
        let _e184 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e184;
    }
    let _e185 = (*rgb_1);
    return _e185;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e168 = (*rgb_2);
    let _e171 = unnamed.worldLightParams[0u];
    boosted = (_e168 * _e171);
    let _e174 = boosted[0u];
    let _e176 = boosted[1u];
    let _e178 = boosted[2u];
    peak = max(_e174, max(_e176, _e178));
    let _e181 = peak;
    if (_e181 > 1f) {
        let _e183 = peak;
        let _e184 = boosted;
        boosted = (_e184 / vec3(_e183));
    }
    let _e187 = boosted;
    return _e187;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e169 = (*c_3);
    (*c_3) = max(_e169, vec3<f32>(0f, 0f, 0f));
    let _e171 = (*c_3);
    cutoff = (_e171 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e173 = (*c_3);
    lo = (_e173 / vec3(12.92f));
    let _e176 = (*c_3);
    hi = pow(((_e176 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e181 = hi;
    let _e182 = lo;
    let _e183 = cutoff;
    return mix(_e181, _e182, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e183));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

    let _e171 = (*role);
    let _e173 = (*role);
    let _e178 = unnamed.packed_indices[(_e171 / 4u)][(_e173 % 4u)];
    let _e181 = (*role);
    let _e183 = (*role);
    let _e188 = unnamed.packed_indices[(_e181 / 4u)][(_e183 % 4u)];
    let _e193 = (*uv);
    let _e194 = textureSample(wired_bindless_images[(_e178 & 4095u)], wired_bindless_samplers[((_e188 >> bitcast<u32>(12i)) & 255u)], _e193);
    c_4 = _e194;
    let _e195 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e195))) == 0i) {
        let _e200 = c_4;
        param_47 = _e200.xyz;
        let _e202 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_4[0u] = _e202.x;
        c_4[1u] = _e202.y;
        c_4[2u] = _e202.z;
    }
    let _e209 = (*slot);
    if (lightmap_slot == (_e209 + 1i)) {
        let _e212 = c_4;
        param_48 = _e212.xyz;
        let _e214 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e214.x;
        c_4[1u] = _e214.y;
        c_4[2u] = _e214.z;
    }
    let _e221 = c_4;
    return _e221;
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
    var phi_1148_: bool;

    let _e233 = (*lower);
    lo_1 = _e233.xyz;
    let _e235 = (*upper);
    hi_1 = _e235.xyz;
    let _e237 = (*ray);
    let _e240 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e237)) / max(abs(_e240), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e244 = lo_1;
    let _e245 = (*eye);
    let _e247 = inv;
    a_1 = ((_e244 - _e245) * _e247);
    let _e249 = hi_1;
    let _e250 = (*eye);
    let _e252 = inv;
    b_1 = ((_e249 - _e250) * _e252);
    let _e254 = a_1;
    let _e255 = b_1;
    nearT = min(_e254, _e255);
    let _e257 = a_1;
    let _e258 = b_1;
    farT = max(_e257, _e258);
    let _e261 = nearT[0u];
    let _e263 = nearT[1u];
    let _e265 = nearT[2u];
    enter = max(0f, max(_e261, max(_e263, _e265)));
    let _e270 = farT[0u];
    let _e272 = farT[1u];
    let _e274 = farT[2u];
    leave = min(1f, min(_e270, min(_e272, _e274)));
    let _e278 = leave;
    let _e279 = enter;
    if (_e278 <= _e279) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e282 = (*lower)[3u];
    let _e284 = scale;
    p_1 = floor((vec4(_e282) / _e284));
    let _e288 = (*upper)[3u];
    let _e290 = scale;
    q_2 = floor((vec4(_e288) / _e290));
    let _e293 = p_1;
    let _e294 = p_1;
    p_1 = ((_e293 - (floor((_e294 / vec4(64f))) * 64f)) / vec4(63f));
    let _e302 = q_2;
    let _e303 = q_2;
    q_2 = ((_e302 - (floor((_e303 / vec4(64f))) * 64f)) / vec4(63f));
    let _e311 = hi_1;
    let _e312 = lo_1;
    extent = ((_e311 - _e312) + vec3<f32>(0f, 0f, 128f));
    let _e315 = lo_1;
    let _e316 = p_1;
    let _e318 = extent;
    lightA = (_e315 + (_e316.xyz * _e318));
    let _e321 = lo_1;
    let _e322 = q_2;
    let _e324 = extent;
    lightB = (_e321 + (_e322.xyz * _e324));
    let _e328 = hi_1[2u];
    let _e330 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e328 - _e330) * 0.4f)));
    let _e335 = (*ray);
    distanceToSurface = max(length(_e335), 0.0001f);
    let _e338 = (*ray);
    let _e339 = distanceToSurface;
    direction = (_e338 / vec3(_e339));
    let _e342 = leave;
    let _e343 = enter;
    strideT = ((_e342 - _e343) * 0.25f);
    let _e346 = distanceToSurface;
    let _e347 = strideT;
    let _e349 = (*extinction);
    stepStops = ((_e346 * _e347) * _e349);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e351 = lo_1;
    let _e352 = (*lamp);
    let _e355 = (*lamp)[3u];
    gridLo = max(_e351, (_e352.xyz - vec3(_e355)));
    let _e359 = hi_1;
    let _e360 = (*lamp);
    let _e363 = (*lamp)[3u];
    gridHi = min(_e359, (_e360.xyz + vec3(_e363)));
    let _e367 = gridHi;
    let _e368 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e367 - _e368), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e372 = i;
        if (_e372 < 4i) {
            let _e374 = (*eye);
            let _e375 = (*ray);
            let _e376 = enter;
            let _e377 = i;
            let _e380 = strideT;
            pos = (_e374 + (_e375 * (_e376 + ((f32(_e377) + 0.5f) * _e380))));
            let _e386 = hi_1[2u];
            let _e388 = pos[2u];
            height = max((_e386 - _e388), 0f);
            let _e391 = pos;
            fold = sin(dot(_e391, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e394 = fold;
            let _e395 = pos;
            let _e397 = fold;
            strata = (_e394 * sin((dot(_e395, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e397)));
            let _e401 = height;
            let _e402 = strata;
            layer = max(0f, (_e401 * (1f + (0.32f * _e402))));
            let _e407 = edge_1;
            let _e408 = layer;
            let _e410 = height;
            let _e416 = strata;
            density = ((smoothstep(0f, _e407, _e408) * (0.78f + (0.42f * min((_e410 / 64f), 1f)))) * (1f + (0.22f * _e416)));
            let _e420 = transmission;
            let _e421 = stepStops;
            let _e423 = density;
            nextT = (_e420 * exp2((-(_e421) * _e423)));
            let _e427 = lightA;
            let _e428 = pos;
            da = (_e427 - _e428);
            let _e430 = lightB;
            let _e431 = pos;
            db = (_e430 - _e431);
            let _e433 = da;
            let _e434 = da;
            fallA = (16384f / (16384f + dot(_e433, _e434)));
            let _e438 = db;
            let _e439 = db;
            fallB = (16384f / (16384f + dot(_e438, _e439)));
            let _e444 = p_1[3u];
            let _e445 = fallA;
            let _e447 = direction;
            let _e448 = da;
            let _e451 = fallA;
            let _e458 = q_2[3u];
            let _e459 = fallB;
            let _e461 = direction;
            let _e462 = db;
            let _e465 = fallB;
            direct = (((_e444 * _e445) * (1f + (((0.65f * dot(_e447, _e448)) * sqrt(_e451)) / 128f))) + ((_e458 * _e459) * (1f + (((0.65f * dot(_e461, _e462)) * sqrt(_e465)) / 128f))));
            let _e473 = p_1[3u];
            let _e475 = q_2[3u];
            let _e479 = direct;
            source = ((1f - (0.12f * max(_e473, _e475))) + (1.1f * _e479));
            let _e482 = transmission;
            let _e483 = nextT;
            let _e485 = source;
            let _e487 = scatter;
            scatter = (_e487 + ((_e482 - _e483) * _e485));
            let _e489 = (*lamp);
            let _e491 = pos;
            toLamp = (_e489.xyz - _e491);
            let _e493 = toLamp;
            let _e494 = toLamp;
            d2_ = dot(_e493, _e494);
            let _e497 = (*lamp)[3u];
            let _e498 = (_e497 > 0f);
            phi_1148_ = _e498;
            if _e498 {
                let _e499 = d2_;
                let _e501 = (*lamp)[3u];
                let _e503 = (*lamp)[3u];
                phi_1148_ = (_e499 < (_e501 * _e503));
            }
            let _e507 = phi_1148_;
            if _e507 {
                let _e508 = pos;
                let _e509 = gridLo;
                let _e511 = gridScale;
                uv_1 = clamp((((_e508 - _e509) * _e511) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e515 = uv_1;
                cell = min(floor(_e515), vec3<f32>(6f, 6f, 1f));
                let _e518 = uv_1;
                let _e519 = cell;
                w = (_e518 - _e519);
                let _e522 = cell[0u];
                x_1 = i32(_e522);
                let _e524 = x_1;
                if (_e524 < 4i) {
                    let _e526 = x_1;
                    let _e529 = (*maskA)[(_e526 & 3i)];
                    local = _e529;
                } else {
                    let _e530 = x_1;
                    let _e533 = (*maskB)[(_e530 & 3i)];
                    local = _e533;
                }
                let _e534 = local;
                a0_ = _e534;
                let _e535 = x_1;
                if (_e535 < 3i) {
                    let _e537 = x_1;
                    let _e541 = (*maskA)[((_e537 + 1i) & 3i)];
                    local_1 = _e541;
                } else {
                    let _e542 = x_1;
                    let _e546 = (*maskB)[((_e542 + 1i) & 3i)];
                    local_1 = _e546;
                }
                let _e547 = local_1;
                a1_ = _e547;
                let _e548 = a0_;
                let _e549 = a1_;
                let _e550 = a0_;
                let _e551 = a1_;
                let _e554 = cell[1u];
                let _e557 = cell[2u];
                packedBits = ((vec4<f32>(_e548, _e549, _e550, _e551) * exp2((-(_e554) - (8f * _e557)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e563 = packedBits;
                bits = floor(_e563);
                let _e565 = bits;
                shifted = floor((_e565 * 0.5f));
                let _e568 = bits;
                let _e569 = shifted;
                let _e572 = shifted;
                let _e573 = shifted;
                let _e579 = w[1u];
                vis = mix((_e568 - (_e569 * 2f)), (_e572 - (floor((_e573 * 0.5f)) * 2f)), vec4(_e579));
                let _e582 = vis;
                let _e584 = vis;
                let _e587 = w[0u];
                slices = mix(_e582.xz, _e584.yw, vec2(_e587));
                let _e591 = slices[0u];
                let _e593 = slices[1u];
                let _e595 = w[2u];
                visibility = mix(_e591, _e593, _e595);
                let _e597 = d2_;
                let _e599 = (*lamp)[3u];
                let _e601 = (*lamp)[3u];
                radial = (1f - (_e597 / (_e599 * _e601)));
                let _e605 = direction;
                let _e606 = toLamp;
                let _e608 = d2_;
                mu = (dot(_e605, _e606) / sqrt((_e608 + 64f)));
                let _e612 = mu;
                denom = (1.2025f - (0.9f * _e612));
                let _e615 = denom;
                let _e616 = denom;
                phase = (0.7975f / (_e615 * sqrt(_e616)));
                let _e620 = transmission;
                let _e621 = nextT;
                let _e623 = visibility;
                let _e625 = radial;
                let _e627 = radial;
                let _e629 = phase;
                let _e631 = shaft;
                shaft = (_e631 + (((((_e620 - _e621) * _e623) * _e625) * _e627) * _e629));
            }
            let _e633 = nextT;
            transmission = _e633;
            continue;
        } else {
            break;
        }
        continuing {
            let _e634 = i;
            i = (_e634 + 1i);
        }
    }
    let _e636 = transmission;
    let _e637 = scatter;
    let _e638 = shaft;
    return vec3<f32>(_e636, _e637, _e638);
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
    var sampledColor0_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var sampledColor1_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
    var sampledColor2_: vec4<f32>;
    var param_64: u32;
    var param_65: vec2<f32>;
    var param_66: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_67: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_68: vec3<f32>;
    var param_69: vec3<f32>;
    var param_70: vec2<f32>;
    var param_71: f32;
    var fogAmount: f32;
    var phi_1641_: bool;
    var phi_1715_: bool;

    let _e211 = unnamed.fogEyeT[3u];
    if (_e211 > 0f) {
        let _e213 = fog_tex_coord_1;
        let _e215 = unnamed.fogEyeT;
        let _e219 = unnamed.fogEyeT;
        param_49 = _e219.xyz;
        param_50 = (_e213 - _e215.xyz);
        let _e222 = unnamed.fogDistanceVector;
        param_51 = _e222;
        let _e224 = unnamed.fogDepthVector;
        param_52 = _e224;
        let _e227 = unnamed.fogEyeT[3u];
        param_53 = _e227;
        let _e229 = unnamed.fogLamp;
        param_54 = _e229;
        let _e231 = unnamed.fogMaskA;
        param_55 = _e231;
        let _e233 = unnamed.fogMaskB;
        param_56 = _e233;
        let _e234 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56));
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
    let _e284 = frag_color0In_1;
    param_57 = _e284.xyz;
    let _e286 = sRGBToLinear_u0028_vf3_u003b((&param_57));
    let _e288 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e286.x, _e286.y, _e286.z, _e288);
    param_58 = 0u;
    let _e293 = frag_tex_coord0_1;
    param_59 = _e293;
    param_60 = 0i;
    let _e294 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor0_ = _e294;
    param_61 = 1u;
    let _e295 = frag_tex_coord1_1;
    param_62 = _e295;
    param_63 = 1i;
    let _e296 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor1_ = _e296;
    param_64 = 2u;
    let _e297 = frag_tex_coord2_1;
    param_65 = _e297;
    param_66 = 2i;
    let _e298 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_64), (&param_65), (&param_66));
    sampledColor2_ = _e298;
    let _e299 = sampledColor0_;
    let _e300 = frag_color0_;
    color0_ = (_e299 * _e300);
    if override_type_3_3 {
        let _e302 = sampledColor1_;
        color1_ = _e302;
        let _e303 = sampledColor2_;
        color2_ = _e303;
        let _e304 = color0_;
        let _e306 = color1_;
        let _e309 = color2_;
        let _e311 = ((_e304.xyz + _e306.xyz) + _e309.xyz);
        let _e313 = color0_[3u];
        let _e315 = color1_[3u];
        let _e318 = color2_[3u];
        base = vec4<f32>(_e311.x, _e311.y, _e311.z, ((_e313 * _e315) * _e318));
    } else {
        if override_type_3_4 {
            let _e324 = sampledColor1_;
            let _e325 = frag_color0_;
            color1_1 = (_e324 * _e325);
            let _e327 = sampledColor2_;
            let _e328 = frag_color0_;
            color2_1 = (_e327 * _e328);
            let _e330 = color0_;
            let _e332 = color1_1;
            let _e335 = color2_1;
            let _e337 = ((_e330.xyz + _e332.xyz) + _e335.xyz);
            let _e339 = color0_[3u];
            let _e341 = color1_1[3u];
            let _e344 = color2_1[3u];
            base = vec4<f32>(_e337.x, _e337.y, _e337.z, ((_e339 * _e341) * _e344));
        } else {
            let _e350 = sampledColor1_;
            color1_2 = _e350;
            let _e351 = sampledColor2_;
            color2_2 = _e351;
            let _e352 = color0_;
            let _e354 = color1_2;
            let _e357 = color2_2;
            let _e359 = ((_e352.xyz * _e354.xyz) * _e357.xyz);
            base[0u] = _e359.x;
            base[1u] = _e359.y;
            base[2u] = _e359.z;
            let _e367 = color0_[3u];
            let _e369 = color1_2[3u];
            let _e372 = color2_2[3u];
            base[3u] = ((_e367 * _e369) * _e372);
        }
    }
    let _e375 = base;
    param_67 = _e375.xyz;
    let _e377 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_67));
    base[0u] = _e377.x;
    base[1u] = _e377.y;
    base[2u] = _e377.z;
    phi_1641_ = override_type_3_5;
    if override_type_3_5 {
        let _e385 = unnamed.worldLightParams;
        phi_1641_ = any((_e385.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e390 = phi_1641_;
    if _e390 {
        let _e393 = unnamed.worldLightParams[1u];
        wetness = clamp(_e393, 0f, 1f);
        let _e397 = unnamed.worldLightParams[2u];
        frost = clamp(_e397, 0f, 1f);
        let _e399 = base;
        luminance = dot(_e399.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e402 = wetness;
        let _e404 = base;
        let _e406 = (_e404.xyz * mix(1f, 0.82f, _e402));
        base[0u] = _e406.x;
        base[1u] = _e406.y;
        base[2u] = _e406.z;
        let _e413 = base;
        let _e415 = luminance;
        let _e417 = luminance;
        let _e419 = luminance;
        let _e421 = frost;
        let _e424 = mix(_e413.xyz, vec3<f32>((_e415 * 0.88f), (_e417 * 0.94f), _e419), vec3((_e421 * 0.55f)));
        base[0u] = _e424.x;
        base[1u] = _e424.y;
        base[2u] = _e424.z;
    }
    let _e433 = unnamed.materialFactors[0u];
    if (_e433 >= 0f) {
        let _e436 = unnamed.materialBaseColor;
        let _e437 = base;
        base = (_e437 * _e436);
    }
    let _e442 = unnamed.packed_indices[2i][3u];
    let _e444 = ((_e442 != 0u) && override_type_3_6);
    phi_1715_ = _e444;
    if _e444 {
        let _e445 = textureDimensions(gtaoMap, 0i);
        phi_1715_ = (vec2<i32>(_e445).x > 8i);
    }
    let _e450 = phi_1715_;
    if _e450 {
        let _e451 = sampledColor0_;
        tint_1 = _e451.xyz;
        if override_type_3_7 {
            let _e453 = sampledColor1_;
            tint_1 = _e453.xyz;
        }
        let _e455 = sampledColor0_;
        baked_1 = _e455.xyz;
        if override_type_3_8 {
            let _e457 = sampledColor1_;
            baked_1 = _e457.xyz;
        }
        if override_type_3_9 {
            let _e459 = sampledColor2_;
            baked_1 = _e459.xyz;
        }
        let _e461 = gl_FragCoord_1;
        let _e464 = textureLoad(gtaoMap, vec2<i32>(_e461.xy), 0i);
        let _e465 = tint_1;
        param_68 = _e465;
        let _e466 = baked_1;
        param_69 = _e466;
        param_70 = _e464.xy;
        let _e469 = gl_FragCoord_1[3u];
        param_71 = _e469;
        let _e470 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_68), (&param_69), (&param_70), (&param_71));
        let _e471 = base;
        let _e473 = (_e471.xyz * _e470);
        base[0u] = _e473.x;
        base[1u] = _e473.y;
        base[2u] = _e473.z;
    }
    let _e480 = color0_;
    let _e483 = unnamed.emissionRadiance;
    let _e486 = base;
    let _e488 = (_e486.xyz + (_e480.xyz * _e483.xyz));
    base[0u] = _e488.x;
    base[1u] = _e488.y;
    base[2u] = _e488.z;
    let _e495 = wired_advanced_fog_enabled_u0028_();
    if _e495 {
        let _e496 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e496;
        if override_type_3_10 {
            let _e497 = fogAmount;
            let _e499 = base;
            let _e501 = (_e499.xyz * (1f - _e497));
            base[0u] = _e501.x;
            base[1u] = _e501.y;
            base[2u] = _e501.z;
        } else {
            if override_type_3_11 {
                let _e508 = fogAmount;
                let _e510 = base;
                base = (_e510 * (1f - _e508));
            } else {
                if override_type_3_12 {
                    let _e512 = fogAmount;
                    let _e515 = base[3u];
                    base[3u] = (_e515 * (1f - _e512));
                } else {
                    let _e518 = base;
                    let _e521 = unnamed.advancedFogColorDensity;
                    let _e523 = fogAmount;
                    let _e525 = mix(_e518.xyz, _e521.xyz, vec3(_e523));
                    base[0u] = _e525.x;
                    base[1u] = _e525.y;
                    base[2u] = _e525.z;
                }
            }
        }
    } else {
        if override_type_3_13 {
            let _e532 = base;
            let _e535 = fog[3u];
            let _e537 = (_e532.xyz * (1f - _e535));
            base[0u] = _e537.x;
            base[1u] = _e537.y;
            base[2u] = _e537.z;
        } else {
            if override_type_3_14 {
                let _e544 = base;
                let _e546 = fog[3u];
                base = (_e544 * (1f - _e546));
            } else {
                if override_type_3_15 {
                    let _e550 = base[3u];
                    let _e552 = fog[3u];
                    base[3u] = (_e550 * (1f - _e552));
                } else {
                    let _e556 = base;
                    let _e557 = fog;
                    let _e559 = fog[3u];
                    base = mix(_e556, _e557, vec4(_e559));
                }
            }
        }
    }
    if override_type_3_16 {
        let _e563 = base[3u];
        if (_e563 == 0f) {
            discard;
        }
    } else {
        if override_type_3_17 {
            let _e565 = base;
            let _e567 = base;
            if (dot(_e565.xyz, _e567.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e571 = base;
    out_color = _e571;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e15 = out_color;
    return _e15;
}
