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

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e157 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e157 + 0.5f));
    let _e162 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e164 = fogType;
    let _e167 = fogType;
    return (((_e162 > 0.5f) && (_e164 >= 1i)) && (_e167 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e157 = wired_advanced_fog_enabled_u0028_();
    if !(_e157) {
        return 0f;
    }
    let _e160 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e160, 0.000001f));
    let _e165 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e165 + 0.5f));
    let _e168 = fogType_1;
    if (_e168 == 1i) {
        let _e172 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e172 <= 0f) {
            return 0f;
        }
        let _e174 = viewDepth;
        let _e177 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e174 / _e177), 0f, 1f);
    }
    let _e182 = unnamed.advancedFogColorDensity[3u];
    let _e184 = viewDepth;
    opticalDepth = (max(_e182, 0f) * _e184);
    let _e186 = fogType_1;
    if (_e186 == 2i) {
        let _e188 = opticalDepth;
        return clamp((1f - exp(-(_e188))), 0f, 1f);
    }
    let _e193 = opticalDepth;
    let _e194 = opticalDepth;
    return clamp((1f - exp(-((_e193 * _e194)))), 0f, 1f);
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

    let _e167 = (*hist)[1u];
    let _e168 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e167 * _e168) - 1f))));
    let _e175 = (*hist)[0u];
    raw = clamp(_e175, 0f, 1f);
    let _e177 = raw;
    let _e178 = raw;
    let _e182 = confidence;
    v = mix(1f, (_e177 * (0.35f + (0.65f * _e178))), _e182);
    let _e184 = (*tint);
    c = clamp(_e184, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e186 = c;
    let _e189 = v;
    let _e191 = c;
    let _e195 = v;
    let _e197 = c;
    let _e201 = v;
    bounce = (((((((((_e186 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e189) - (_e191 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e195) + (_e197 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e201);
    let _e203 = (*baked);
    light = dot(_e203, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e205 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e205)));
    let _e209 = weight;
    let _e211 = v;
    let _e213 = v;
    gain = (1f - (((0.72f * _e209) * _e211) * (1f - _e213)));
    let _e217 = gain;
    let _e218 = bounce;
    let _e219 = v;
    let _e222 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e218, vec3(_e219), vec3<f32>(1f, 1f, 1f)), vec3(_e222)) * _e217);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e157 = (*shell);
    filtered = (1f + ((_e157 - 1f) * 0.35f));
    let _e161 = (*opaque);
    let _e162 = filtered;
    let _e164 = (*opaque);
    let _e165 = filtered;
    return select(_e165, _e164, (_e161 < _e162));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_366_: bool;

    let _e160 = (*receiver);
    let _e161 = (*bias);
    z = (_e160 - _e161);
    let _e163 = (*modelDepth);
    let _e164 = z;
    let _e165 = (_e163 >= _e164);
    phi_366_ = _e165;
    if !(_e165) {
        let _e167 = (*worldDepth);
        let _e168 = (*modelDepth);
        let _e170 = (*worldDepth);
        let _e171 = z;
        phi_366_ = ((_e167 > _e168) && (_e170 < _e171));
    }
    let _e175 = phi_366_;
    if _e175 {
        return 1f;
    }
    let _e176 = (*receiver);
    let _e177 = (*modelDepth);
    gap = ((_e176 - _e177) * 8192f);
    let _e180 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e180)));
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

    let _e190 = (*receiver_1);
    let _e191 = (*bias_1);
    z_1 = (_e190 - _e191);
    let _e193 = (*d00_);
    let _e194 = (*d10_);
    let _e196 = (*d01_);
    let _e197 = (*d11_);
    let _e200 = z_1;
    if (min(min(_e193, _e194), min(_e196, _e197)) >= _e200) {
        return 1f;
    }
    let _e202 = (*worldDepth_1);
    param = _e202;
    let _e203 = (*d00_);
    param_1 = _e203;
    let _e204 = (*receiver_1);
    param_2 = _e204;
    let _e205 = (*bias_1);
    param_3 = _e205;
    let _e206 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e206;
    let _e207 = (*worldDepth_1);
    param_4 = _e207;
    let _e208 = (*d10_);
    param_5 = _e208;
    let _e209 = (*receiver_1);
    param_6 = _e209;
    let _e210 = (*bias_1);
    param_7 = _e210;
    let _e211 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e211;
    let _e212 = (*worldDepth_1);
    param_8 = _e212;
    let _e213 = (*d01_);
    param_9 = _e213;
    let _e214 = (*receiver_1);
    param_10 = _e214;
    let _e215 = (*bias_1);
    param_11 = _e215;
    let _e216 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e216;
    let _e217 = (*worldDepth_1);
    param_12 = _e217;
    let _e218 = (*d11_);
    param_13 = _e218;
    let _e219 = (*receiver_1);
    param_14 = _e219;
    let _e220 = (*bias_1);
    param_15 = _e220;
    let _e221 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e221;
    let _e222 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e222);
    let _e224 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e224);
    let _e226 = a;
    let _e227 = b;
    let _e228 = a;
    let _e230 = (*x);
    row0_ = (_e226 + ((_e227 - _e228) * _e230));
    let _e233 = c_1;
    let _e234 = d;
    let _e235 = c_1;
    let _e237 = (*x);
    row1_ = (_e233 + ((_e234 - _e235) * _e237));
    let _e240 = row0_;
    let _e241 = row1_;
    let _e242 = row0_;
    let _e244 = (*y);
    mean = (_e240 + ((_e241 - _e242) * _e244));
    let _e247 = a;
    let _e248 = a;
    let _e250 = b;
    let _e251 = b;
    let _e253 = a;
    let _e254 = a;
    let _e257 = (*x);
    sq0_ = ((_e247 * _e248) + (((_e250 * _e251) - (_e253 * _e254)) * _e257));
    let _e260 = c_1;
    let _e261 = c_1;
    let _e263 = d;
    let _e264 = d;
    let _e266 = c_1;
    let _e267 = c_1;
    let _e270 = (*x);
    sq1_ = ((_e260 * _e261) + (((_e263 * _e264) - (_e266 * _e267)) * _e270));
    let _e273 = sq0_;
    let _e274 = sq1_;
    let _e275 = sq0_;
    let _e277 = (*y);
    let _e280 = mean;
    let _e281 = mean;
    variance = ((_e273 + ((_e274 - _e275) * _e277)) - (_e280 * _e281));
    let _e284 = mean;
    let _e285 = variance;
    return (_e284 - (1.75f * _e285));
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

    let _e168 = (*q);
    let _e174 = textureLoad(shadowMap, vec2<i32>(_e168.x, _e168.y), i32(_e168.z), 0i);
    let _e175 = (*q);
    let _e176 = (_e175 + vec3<i32>(1i, 0i, 0i));
    let _e182 = textureLoad(shadowMap, vec2<i32>(_e176.x, _e176.y), i32(_e176.z), 0i);
    let _e183 = (*q);
    let _e184 = (_e183 + vec3<i32>(0i, 1i, 0i));
    let _e190 = textureLoad(shadowMap, vec2<i32>(_e184.x, _e184.y), i32(_e184.z), 0i);
    let _e191 = (*q);
    let _e192 = (_e191 + vec3<i32>(1i, 1i, 0i));
    let _e198 = textureLoad(shadowMap, vec2<i32>(_e192.x, _e192.y), i32(_e192.z), 0i);
    let _e199 = (*world);
    param_16 = _e199;
    param_17 = _e174.x;
    param_18 = _e182.x;
    param_19 = _e190.x;
    param_20 = _e198.x;
    let _e205 = (*f)[0u];
    param_21 = _e205;
    let _e207 = (*f)[1u];
    param_22 = _e207;
    let _e208 = (*z_2);
    param_23 = _e208;
    let _e209 = (*bias_2);
    param_24 = _e209;
    let _e210 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e210;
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
        let _e179 = c_2;
        if (_e179 < 3i) {
            let _e181 = c_2;
            let _e184 = unnamed.cascadeMVP[_e181];
            let _e185 = (*worldPos);
            p = (_e184 * vec4<f32>(_e185.x, _e185.y, _e185.z, 1f)).xyz;
            let _e193 = p[0u];
            let _e196 = p[1u];
            let _e199 = (max(abs(_e193), abs(_e196)) >= 0.99f);
            phi_618_ = _e199;
            if !(_e199) {
                let _e202 = p[2u];
                phi_618_ = (_e202 <= 0f);
            }
            let _e205 = phi_618_;
            phi_625_ = _e205;
            if !(_e205) {
                let _e208 = p[2u];
                phi_625_ = (_e208 >= 1f);
            }
            let _e211 = phi_625_;
            if _e211 {
                continue;
            }
            let _e212 = c_2;
            (*outCascade) = _e212;
            let _e213 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e213).y;
            let _e216 = p;
            let _e220 = edge;
            texel = ((_e216.xy + vec2(1f)) * (0.5f * f32(_e220)));
            let _e224 = texel;
            let _e225 = vec2<i32>(_e224);
            let _e226 = c_2;
            let _e229 = vec3<i32>(_e225.x, _e225.y, _e226);
            let _e235 = textureLoad(shadowMap, vec2<i32>(_e229.x, _e229.y), i32(_e229.z), 0i);
            world_1 = _e235.x;
            let _e237 = texel;
            let _e240 = vec2<i32>((_e237 - vec2(0.5f)));
            let _e241 = c_2;
            let _e245 = edge;
            q_1 = (vec3<i32>(_e240.x, _e240.y, _e241) + vec3<i32>(_e245, 0i, 0i));
            let _e248 = texel;
            f_1 = fract((_e248 - vec2(0.5f)));
            let _e252 = c_2;
            let _e253 = c_2;
            bias_3 = ((1.5f + (f32((_e252 * _e253)) * 2f)) / 8192f);
            let _e259 = q_1;
            param_25 = _e259;
            let _e260 = f_1;
            param_26 = _e260;
            let _e261 = world_1;
            param_27 = _e261;
            let _e263 = p[2u];
            param_28 = _e263;
            let _e264 = bias_3;
            param_29 = _e264;
            let _e265 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e265;
            let _e268 = unnamed.cascadeSplits[3u];
            if (_e268 <= 0f) {
                let _e270 = opaque_1;
                return _e270;
            }
            let _e271 = q_1;
            let _e272 = edge;
            param_30 = (_e271 + vec3<i32>(_e272, 0i, 0i));
            let _e275 = f_1;
            param_31 = _e275;
            let _e276 = world_1;
            param_32 = _e276;
            let _e278 = p[2u];
            param_33 = _e278;
            let _e279 = bias_3;
            param_34 = _e279;
            let _e280 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e280;
            let _e281 = opaque_1;
            param_35 = _e281;
            let _e282 = shell_1;
            param_36 = _e282;
            let _e283 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e283;
        } else {
            break;
        }
        continuing {
            let _e284 = c_2;
            c_2 = (_e284 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e160 = (*rgb);
    let _e161 = shadowData_1;
    param_37 = _e161.xyz;
    let _e164 = shadowData_1[3u];
    param_38 = _e164;
    let _e165 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e166 = param_39;
    ignoredCascade = _e166;
    return (_e160 * _e165);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e155 = (*staticLighting);
    return (_e155 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;

    param_40 = lightmap_slot;
    let _e158 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e158) {
        let _e160 = (*rgb_1);
        return _e160;
    }
    if override_type_3_ {
        let _e161 = (*rgb_1);
        param_41 = _e161;
        let _e162 = frag_tex_coord0_1;
        param_42 = _e162;
        let _e163 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e163;
    }
    let _e164 = (*rgb_1);
    return _e164;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e157 = (*rgb_2);
    let _e160 = unnamed.worldLightParams[0u];
    boosted = (_e157 * _e160);
    let _e163 = boosted[0u];
    let _e165 = boosted[1u];
    let _e167 = boosted[2u];
    peak = max(_e163, max(_e165, _e167));
    let _e170 = peak;
    if (_e170 > 1f) {
        let _e172 = peak;
        let _e173 = boosted;
        boosted = (_e173 / vec3(_e172));
    }
    let _e176 = boosted;
    return _e176;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e158 = (*c_3);
    (*c_3) = max(_e158, vec3<f32>(0f, 0f, 0f));
    let _e160 = (*c_3);
    cutoff = (_e160 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e162 = (*c_3);
    lo = (_e162 / vec3(12.92f));
    let _e165 = (*c_3);
    hi = pow(((_e165 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e170 = hi;
    let _e171 = lo;
    let _e172 = cutoff;
    return mix(_e170, _e171, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e172));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_43: vec3<f32>;
    var param_44: vec3<f32>;

    let _e160 = (*role);
    let _e162 = (*role);
    let _e167 = unnamed.packed_indices[(_e160 / 4u)][(_e162 % 4u)];
    let _e170 = (*role);
    let _e172 = (*role);
    let _e177 = unnamed.packed_indices[(_e170 / 4u)][(_e172 % 4u)];
    let _e182 = (*uv);
    let _e183 = textureSample(wired_bindless_images[(_e167 & 4095u)], wired_bindless_samplers[((_e177 >> bitcast<u32>(12i)) & 255u)], _e182);
    c_4 = _e183;
    let _e184 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e184))) == 0i) {
        let _e189 = c_4;
        param_43 = _e189.xyz;
        let _e191 = sRGBToLinear_u0028_vf3_u003b((&param_43));
        c_4[0u] = _e191.x;
        c_4[1u] = _e191.y;
        c_4[2u] = _e191.z;
    }
    let _e198 = (*slot);
    if (lightmap_slot == (_e198 + 1i)) {
        let _e201 = c_4;
        param_44 = _e201.xyz;
        let _e203 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_44));
        c_4[0u] = _e203.x;
        c_4[1u] = _e203.y;
        c_4[2u] = _e203.z;
    }
    let _e210 = c_4;
    return _e210;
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
    var phi_1128_: bool;

    let _e222 = (*lower);
    lo_1 = _e222.xyz;
    let _e224 = (*upper);
    hi_1 = _e224.xyz;
    let _e226 = (*ray);
    let _e229 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e226)) / max(abs(_e229), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e233 = lo_1;
    let _e234 = (*eye);
    let _e236 = inv;
    a_1 = ((_e233 - _e234) * _e236);
    let _e238 = hi_1;
    let _e239 = (*eye);
    let _e241 = inv;
    b_1 = ((_e238 - _e239) * _e241);
    let _e243 = a_1;
    let _e244 = b_1;
    nearT = min(_e243, _e244);
    let _e246 = a_1;
    let _e247 = b_1;
    farT = max(_e246, _e247);
    let _e250 = nearT[0u];
    let _e252 = nearT[1u];
    let _e254 = nearT[2u];
    enter = max(0f, max(_e250, max(_e252, _e254)));
    let _e259 = farT[0u];
    let _e261 = farT[1u];
    let _e263 = farT[2u];
    leave = min(1f, min(_e259, min(_e261, _e263)));
    let _e267 = leave;
    let _e268 = enter;
    if (_e267 <= _e268) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e271 = (*lower)[3u];
    let _e273 = scale;
    p_1 = floor((vec4(_e271) / _e273));
    let _e277 = (*upper)[3u];
    let _e279 = scale;
    q_2 = floor((vec4(_e277) / _e279));
    let _e282 = p_1;
    let _e283 = p_1;
    p_1 = ((_e282 - (floor((_e283 / vec4(64f))) * 64f)) / vec4(63f));
    let _e291 = q_2;
    let _e292 = q_2;
    q_2 = ((_e291 - (floor((_e292 / vec4(64f))) * 64f)) / vec4(63f));
    let _e300 = hi_1;
    let _e301 = lo_1;
    extent = ((_e300 - _e301) + vec3<f32>(0f, 0f, 128f));
    let _e304 = lo_1;
    let _e305 = p_1;
    let _e307 = extent;
    lightA = (_e304 + (_e305.xyz * _e307));
    let _e310 = lo_1;
    let _e311 = q_2;
    let _e313 = extent;
    lightB = (_e310 + (_e311.xyz * _e313));
    let _e317 = hi_1[2u];
    let _e319 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e317 - _e319) * 0.4f)));
    let _e324 = (*ray);
    distanceToSurface = max(length(_e324), 0.0001f);
    let _e327 = (*ray);
    let _e328 = distanceToSurface;
    direction = (_e327 / vec3(_e328));
    let _e331 = leave;
    let _e332 = enter;
    strideT = ((_e331 - _e332) * 0.25f);
    let _e335 = distanceToSurface;
    let _e336 = strideT;
    let _e338 = (*extinction);
    stepStops = ((_e335 * _e336) * _e338);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e340 = lo_1;
    let _e341 = (*lamp);
    let _e344 = (*lamp)[3u];
    gridLo = max(_e340, (_e341.xyz - vec3(_e344)));
    let _e348 = hi_1;
    let _e349 = (*lamp);
    let _e352 = (*lamp)[3u];
    gridHi = min(_e348, (_e349.xyz + vec3(_e352)));
    let _e356 = gridHi;
    let _e357 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e356 - _e357), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e361 = i;
        if (_e361 < 4i) {
            let _e363 = (*eye);
            let _e364 = (*ray);
            let _e365 = enter;
            let _e366 = i;
            let _e369 = strideT;
            pos = (_e363 + (_e364 * (_e365 + ((f32(_e366) + 0.5f) * _e369))));
            let _e375 = hi_1[2u];
            let _e377 = pos[2u];
            height = max((_e375 - _e377), 0f);
            let _e380 = pos;
            fold = sin(dot(_e380, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e383 = fold;
            let _e384 = pos;
            let _e386 = fold;
            strata = (_e383 * sin((dot(_e384, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e386)));
            let _e390 = height;
            let _e391 = strata;
            layer = max(0f, (_e390 * (1f + (0.32f * _e391))));
            let _e396 = edge_1;
            let _e397 = layer;
            let _e399 = height;
            let _e405 = strata;
            density = ((smoothstep(0f, _e396, _e397) * (0.78f + (0.42f * min((_e399 / 64f), 1f)))) * (1f + (0.22f * _e405)));
            let _e409 = transmission;
            let _e410 = stepStops;
            let _e412 = density;
            nextT = (_e409 * exp2((-(_e410) * _e412)));
            let _e416 = lightA;
            let _e417 = pos;
            da = (_e416 - _e417);
            let _e419 = lightB;
            let _e420 = pos;
            db = (_e419 - _e420);
            let _e422 = da;
            let _e423 = da;
            fallA = (16384f / (16384f + dot(_e422, _e423)));
            let _e427 = db;
            let _e428 = db;
            fallB = (16384f / (16384f + dot(_e427, _e428)));
            let _e433 = p_1[3u];
            let _e434 = fallA;
            let _e436 = direction;
            let _e437 = da;
            let _e440 = fallA;
            let _e447 = q_2[3u];
            let _e448 = fallB;
            let _e450 = direction;
            let _e451 = db;
            let _e454 = fallB;
            direct = (((_e433 * _e434) * (1f + (((0.65f * dot(_e436, _e437)) * sqrt(_e440)) / 128f))) + ((_e447 * _e448) * (1f + (((0.65f * dot(_e450, _e451)) * sqrt(_e454)) / 128f))));
            let _e462 = p_1[3u];
            let _e464 = q_2[3u];
            let _e468 = direct;
            source = ((1f - (0.12f * max(_e462, _e464))) + (1.1f * _e468));
            let _e471 = transmission;
            let _e472 = nextT;
            let _e474 = source;
            let _e476 = scatter;
            scatter = (_e476 + ((_e471 - _e472) * _e474));
            let _e478 = (*lamp);
            let _e480 = pos;
            toLamp = (_e478.xyz - _e480);
            let _e482 = toLamp;
            let _e483 = toLamp;
            d2_ = dot(_e482, _e483);
            let _e486 = (*lamp)[3u];
            let _e487 = (_e486 > 0f);
            phi_1128_ = _e487;
            if _e487 {
                let _e488 = d2_;
                let _e490 = (*lamp)[3u];
                let _e492 = (*lamp)[3u];
                phi_1128_ = (_e488 < (_e490 * _e492));
            }
            let _e496 = phi_1128_;
            if _e496 {
                let _e497 = pos;
                let _e498 = gridLo;
                let _e500 = gridScale;
                uv_1 = clamp((((_e497 - _e498) * _e500) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e504 = uv_1;
                cell = min(floor(_e504), vec3<f32>(6f, 6f, 1f));
                let _e507 = uv_1;
                let _e508 = cell;
                w = (_e507 - _e508);
                let _e511 = cell[0u];
                x_1 = i32(_e511);
                let _e513 = x_1;
                if (_e513 < 4i) {
                    let _e515 = x_1;
                    let _e518 = (*maskA)[(_e515 & 3i)];
                    local = _e518;
                } else {
                    let _e519 = x_1;
                    let _e522 = (*maskB)[(_e519 & 3i)];
                    local = _e522;
                }
                let _e523 = local;
                a0_ = _e523;
                let _e524 = x_1;
                if (_e524 < 3i) {
                    let _e526 = x_1;
                    let _e530 = (*maskA)[((_e526 + 1i) & 3i)];
                    local_1 = _e530;
                } else {
                    let _e531 = x_1;
                    let _e535 = (*maskB)[((_e531 + 1i) & 3i)];
                    local_1 = _e535;
                }
                let _e536 = local_1;
                a1_ = _e536;
                let _e537 = a0_;
                let _e538 = a1_;
                let _e539 = a0_;
                let _e540 = a1_;
                let _e543 = cell[1u];
                let _e546 = cell[2u];
                packedBits = ((vec4<f32>(_e537, _e538, _e539, _e540) * exp2((-(_e543) - (8f * _e546)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e552 = packedBits;
                bits = floor(_e552);
                let _e554 = bits;
                shifted = floor((_e554 * 0.5f));
                let _e557 = bits;
                let _e558 = shifted;
                let _e561 = shifted;
                let _e562 = shifted;
                let _e568 = w[1u];
                vis = mix((_e557 - (_e558 * 2f)), (_e561 - (floor((_e562 * 0.5f)) * 2f)), vec4(_e568));
                let _e571 = vis;
                let _e573 = vis;
                let _e576 = w[0u];
                slices = mix(_e571.xz, _e573.yw, vec2(_e576));
                let _e580 = slices[0u];
                let _e582 = slices[1u];
                let _e584 = w[2u];
                visibility = mix(_e580, _e582, _e584);
                let _e586 = d2_;
                let _e588 = (*lamp)[3u];
                let _e590 = (*lamp)[3u];
                radial = (1f - (_e586 / (_e588 * _e590)));
                let _e594 = direction;
                let _e595 = toLamp;
                let _e597 = d2_;
                mu = (dot(_e594, _e595) / sqrt((_e597 + 64f)));
                let _e601 = mu;
                denom = (1.2025f - (0.9f * _e601));
                let _e604 = denom;
                let _e605 = denom;
                phase = (0.7975f / (_e604 * sqrt(_e605)));
                let _e609 = transmission;
                let _e610 = nextT;
                let _e612 = visibility;
                let _e614 = radial;
                let _e616 = radial;
                let _e618 = phase;
                let _e620 = shaft;
                shaft = (_e620 + (((((_e609 - _e610) * _e612) * _e614) * _e616) * _e618));
            }
            let _e622 = nextT;
            transmission = _e622;
            continue;
        } else {
            break;
        }
        continuing {
            let _e623 = i;
            i = (_e623 + 1i);
        }
    }
    let _e625 = transmission;
    let _e626 = scatter;
    let _e627 = shaft;
    return vec3<f32>(_e625, _e626, _e627);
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
    var phi_1509_: bool;
    var phi_1583_: bool;

    let _e184 = unnamed.fogEyeT[3u];
    if (_e184 > 0f) {
        let _e186 = fog_tex_coord_1;
        let _e188 = unnamed.fogEyeT;
        let _e192 = unnamed.fogEyeT;
        param_45 = _e192.xyz;
        param_46 = (_e186 - _e188.xyz);
        let _e195 = unnamed.fogDistanceVector;
        param_47 = _e195;
        let _e197 = unnamed.fogDepthVector;
        param_48 = _e197;
        let _e200 = unnamed.fogEyeT[3u];
        param_49 = _e200;
        let _e202 = unnamed.fogLamp;
        param_50 = _e202;
        let _e204 = unnamed.fogMaskA;
        param_51 = _e204;
        let _e206 = unnamed.fogMaskB;
        param_52 = _e206;
        let _e207 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_45), (&param_46), (&param_47), (&param_48), (&param_49), (&param_50), (&param_51), (&param_52));
        transfer = _e207;
        let _e209 = transfer[0u];
        opacity = (1f - _e209);
        let _e212 = unnamed.fogColor;
        let _e215 = transfer[1u];
        let _e218 = unnamed.fogRgb;
        let _e221 = transfer[2u];
        let _e224 = opacity;
        let _e227 = (((_e212.xyz * _e215) + (_e218.xyz * _e221)) / vec3(max(_e224, 0.000001f)));
        let _e228 = opacity;
        let _e231 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e227.x, _e227.y, _e227.z, (_e228 * _e231));
    } else {
        let _e240 = unnamed.packed_indices[0i][3u];
        let _e246 = unnamed.packed_indices[0i][3u];
        let _e251 = fog_tex_coord_1;
        let _e253 = textureSample(wired_bindless_images[(_e240 & 4095u)], wired_bindless_samplers[((_e246 >> bitcast<u32>(12i)) & 255u)], _e251.xy);
        let _e255 = unnamed.fogColor;
        fog = (_e253 * _e255);
    }
    param_53 = 0u;
    let _e257 = frag_tex_coord0_1;
    param_54 = _e257;
    param_55 = 0i;
    let _e258 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor0_ = _e258;
    let _e259 = sampledColor0_;
    color0_ = _e259;
    let _e260 = color0_;
    base = _e260;
    let _e261 = color0_;
    base = _e261;
    let _e262 = base;
    param_56 = _e262.xyz;
    let _e264 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_56));
    base[0u] = _e264.x;
    base[1u] = _e264.y;
    base[2u] = _e264.z;
    phi_1509_ = override_type_3_1;
    if override_type_3_1 {
        let _e272 = unnamed.worldLightParams;
        phi_1509_ = any((_e272.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e277 = phi_1509_;
    if _e277 {
        let _e280 = unnamed.worldLightParams[1u];
        wetness = clamp(_e280, 0f, 1f);
        let _e284 = unnamed.worldLightParams[2u];
        frost = clamp(_e284, 0f, 1f);
        let _e286 = base;
        luminance = dot(_e286.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e289 = wetness;
        let _e291 = base;
        let _e293 = (_e291.xyz * mix(1f, 0.82f, _e289));
        base[0u] = _e293.x;
        base[1u] = _e293.y;
        base[2u] = _e293.z;
        let _e300 = base;
        let _e302 = luminance;
        let _e304 = luminance;
        let _e306 = luminance;
        let _e308 = frost;
        let _e311 = mix(_e300.xyz, vec3<f32>((_e302 * 0.88f), (_e304 * 0.94f), _e306), vec3((_e308 * 0.55f)));
        base[0u] = _e311.x;
        base[1u] = _e311.y;
        base[2u] = _e311.z;
    }
    let _e320 = unnamed.materialFactors[0u];
    if (_e320 >= 0f) {
        let _e323 = unnamed.materialBaseColor;
        let _e324 = base;
        base = (_e324 * _e323);
    }
    let _e329 = unnamed.packed_indices[2i][3u];
    let _e331 = ((_e329 != 0u) && override_type_3_2);
    phi_1583_ = _e331;
    if _e331 {
        let _e332 = textureDimensions(gtaoMap, 0i);
        phi_1583_ = (vec2<i32>(_e332).x > 8i);
    }
    let _e337 = phi_1583_;
    if _e337 {
        let _e338 = sampledColor0_;
        tint_1 = _e338.xyz;
        let _e340 = sampledColor0_;
        baked_1 = _e340.xyz;
        let _e342 = gl_FragCoord_1;
        let _e345 = textureLoad(gtaoMap, vec2<i32>(_e342.xy), 0i);
        let _e346 = tint_1;
        param_57 = _e346;
        let _e347 = baked_1;
        param_58 = _e347;
        param_59 = _e345.xy;
        let _e350 = gl_FragCoord_1[3u];
        param_60 = _e350;
        let _e351 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_57), (&param_58), (&param_59), (&param_60));
        let _e352 = base;
        let _e354 = (_e352.xyz * _e351);
        base[0u] = _e354.x;
        base[1u] = _e354.y;
        base[2u] = _e354.z;
    }
    let _e361 = color0_;
    let _e364 = unnamed.emissionRadiance;
    let _e367 = base;
    let _e369 = (_e367.xyz + (_e361.xyz * _e364.xyz));
    base[0u] = _e369.x;
    base[1u] = _e369.y;
    base[2u] = _e369.z;
    let _e376 = wired_advanced_fog_enabled_u0028_();
    if _e376 {
        let _e377 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e377;
        if override_type_3_3 {
            let _e378 = fogAmount;
            let _e380 = base;
            let _e382 = (_e380.xyz * (1f - _e378));
            base[0u] = _e382.x;
            base[1u] = _e382.y;
            base[2u] = _e382.z;
        } else {
            if override_type_3_4 {
                let _e389 = fogAmount;
                let _e391 = base;
                base = (_e391 * (1f - _e389));
            } else {
                if override_type_3_5 {
                    let _e393 = fogAmount;
                    let _e396 = base[3u];
                    base[3u] = (_e396 * (1f - _e393));
                } else {
                    let _e399 = base;
                    let _e402 = unnamed.advancedFogColorDensity;
                    let _e404 = fogAmount;
                    let _e406 = mix(_e399.xyz, _e402.xyz, vec3(_e404));
                    base[0u] = _e406.x;
                    base[1u] = _e406.y;
                    base[2u] = _e406.z;
                }
            }
        }
    } else {
        if override_type_3_6 {
            let _e413 = base;
            let _e416 = fog[3u];
            let _e418 = (_e413.xyz * (1f - _e416));
            base[0u] = _e418.x;
            base[1u] = _e418.y;
            base[2u] = _e418.z;
        } else {
            if override_type_3_7 {
                let _e425 = base;
                let _e427 = fog[3u];
                base = (_e425 * (1f - _e427));
            } else {
                if override_type_3_8 {
                    let _e431 = base[3u];
                    let _e433 = fog[3u];
                    base[3u] = (_e431 * (1f - _e433));
                } else {
                    let _e437 = base;
                    let _e438 = fog;
                    let _e440 = fog[3u];
                    base = mix(_e437, _e438, vec4(_e440));
                }
            }
        }
    }
    if override_type_3_9 {
        let _e444 = base[3u];
        if (_e444 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e446 = base;
            let _e448 = base;
            if (dot(_e446.xyz, _e448.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e452 = base;
    out_color = _e452;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e9 = out_color;
    return _e9;
}
