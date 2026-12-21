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
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
override override_type_3_15: bool = (acff == 1i);
override override_type_3_16: bool = (acff == 2i);
override override_type_3_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_18: bool = (discard_mode == 1i);
override override_type_3_19: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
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

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e161 = (*worldDepth);
    let _e162 = (*receiver);
    let _e163 = (*bias);
    world = select(1f, 0.88f, (_e161 < (_e162 - _e163)));
    let _e167 = world;
    let _e168 = (*shell);
    let _e169 = world;
    filtered = (_e167 + ((_e168 - _e169) * 0.35f));
    let _e173 = (*opaque);
    let _e174 = filtered;
    let _e176 = (*opaque);
    let _e177 = filtered;
    return select(_e177, _e176, (_e173 < _e174));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_368_: bool;

    let _e161 = (*receiver_1);
    let _e162 = (*bias_1);
    z = (_e161 - _e162);
    let _e164 = (*worldDepth_1);
    let _e165 = z;
    world_1 = select(1f, 0.88f, (_e164 < _e165));
    let _e168 = (*modelDepth);
    let _e169 = z;
    let _e170 = (_e168 >= _e169);
    phi_368_ = _e170;
    if !(_e170) {
        let _e172 = (*worldDepth_1);
        let _e173 = (*modelDepth);
        let _e175 = (*worldDepth_1);
        let _e176 = z;
        phi_368_ = ((_e172 > _e173) && (_e175 < _e176));
    }
    let _e180 = phi_368_;
    if _e180 {
        let _e181 = world_1;
        return _e181;
    }
    let _e182 = (*receiver_1);
    let _e183 = (*modelDepth);
    gap = ((_e182 - _e183) * 8192f);
    let _e186 = world_1;
    let _e187 = gap;
    return (_e186 * (0.48f + (0.52f * smoothstep(80f, 112f, _e187))));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_2: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_2: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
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
    var c: f32;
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

    let _e190 = (*receiver_2);
    let _e191 = (*bias_2);
    z_1 = (_e190 - _e191);
    let _e193 = (*d00_);
    let _e194 = z_1;
    let _e196 = (*d10_);
    let _e197 = z_1;
    let _e200 = (*d01_);
    let _e201 = z_1;
    let _e204 = (*d11_);
    let _e205 = z_1;
    if ((((_e193 >= _e194) && (_e196 >= _e197)) && (_e200 >= _e201)) && (_e204 >= _e205)) {
        let _e208 = (*worldDepth_2);
        let _e209 = z_1;
        return select(1f, 0.88f, (_e208 < _e209));
    }
    let _e212 = (*worldDepth_2);
    param = _e212;
    let _e213 = (*d00_);
    param_1 = _e213;
    let _e214 = (*receiver_2);
    param_2 = _e214;
    let _e215 = (*bias_2);
    param_3 = _e215;
    let _e216 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e216;
    let _e217 = (*worldDepth_2);
    param_4 = _e217;
    let _e218 = (*d10_);
    param_5 = _e218;
    let _e219 = (*receiver_2);
    param_6 = _e219;
    let _e220 = (*bias_2);
    param_7 = _e220;
    let _e221 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e221;
    let _e222 = (*worldDepth_2);
    param_8 = _e222;
    let _e223 = (*d01_);
    param_9 = _e223;
    let _e224 = (*receiver_2);
    param_10 = _e224;
    let _e225 = (*bias_2);
    param_11 = _e225;
    let _e226 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e226;
    let _e227 = (*worldDepth_2);
    param_12 = _e227;
    let _e228 = (*d11_);
    param_13 = _e228;
    let _e229 = (*receiver_2);
    param_14 = _e229;
    let _e230 = (*bias_2);
    param_15 = _e230;
    let _e231 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e231;
    let _e232 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e232);
    let _e234 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e234);
    let _e236 = a;
    let _e237 = b;
    let _e238 = a;
    let _e240 = (*x);
    row0_ = (_e236 + ((_e237 - _e238) * _e240));
    let _e243 = c;
    let _e244 = d;
    let _e245 = c;
    let _e247 = (*x);
    row1_ = (_e243 + ((_e244 - _e245) * _e247));
    let _e250 = row0_;
    let _e251 = row1_;
    let _e252 = row0_;
    let _e254 = (*y);
    mean = (_e250 + ((_e251 - _e252) * _e254));
    let _e257 = a;
    let _e258 = a;
    let _e260 = b;
    let _e261 = b;
    let _e263 = a;
    let _e264 = a;
    let _e267 = (*x);
    sq0_ = ((_e257 * _e258) + (((_e260 * _e261) - (_e263 * _e264)) * _e267));
    let _e270 = c;
    let _e271 = c;
    let _e273 = d;
    let _e274 = d;
    let _e276 = c;
    let _e277 = c;
    let _e280 = (*x);
    sq1_ = ((_e270 * _e271) + (((_e273 * _e274) - (_e276 * _e277)) * _e280));
    let _e283 = sq0_;
    let _e284 = sq1_;
    let _e285 = sq0_;
    let _e287 = (*y);
    let _e290 = mean;
    let _e291 = mean;
    variance = ((_e283 + ((_e284 - _e285) * _e287)) - (_e290 * _e291));
    let _e294 = mean;
    let _e295 = variance;
    return (_e294 - (1.75f * _e295));
}

fn wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b(q: ptr<function, vec3<i32>>, f: ptr<function, vec2<f32>>, world_2: ptr<function, f32>, z_2: ptr<function, f32>, bias_3: ptr<function, f32>) -> f32 {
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
    let _e199 = (*world_2);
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
    let _e209 = (*bias_3);
    param_24 = _e209;
    let _e210 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e210;
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c_1: i32;
    var p: vec3<f32>;
    var edge: i32;
    var texel: vec2<f32>;
    var world_3: f32;
    var q_1: vec3<i32>;
    var f_1: vec2<f32>;
    var bias_4: f32;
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
    var param_37: f32;
    var param_38: f32;
    var param_39: f32;
    var phi_642_: bool;
    var phi_649_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e182 = c_1;
        if (_e182 < 3i) {
            let _e184 = c_1;
            let _e187 = unnamed.cascadeMVP[_e184];
            let _e188 = (*worldPos);
            p = (_e187 * vec4<f32>(_e188.x, _e188.y, _e188.z, 1f)).xyz;
            let _e196 = p[0u];
            let _e199 = p[1u];
            let _e202 = (max(abs(_e196), abs(_e199)) >= 0.99f);
            phi_642_ = _e202;
            if !(_e202) {
                let _e205 = p[2u];
                phi_642_ = (_e205 <= 0f);
            }
            let _e208 = phi_642_;
            phi_649_ = _e208;
            if !(_e208) {
                let _e211 = p[2u];
                phi_649_ = (_e211 >= 1f);
            }
            let _e214 = phi_649_;
            if _e214 {
                continue;
            }
            let _e215 = c_1;
            (*outCascade) = _e215;
            let _e216 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e216).y;
            let _e219 = p;
            let _e223 = edge;
            texel = ((_e219.xy + vec2(1f)) * (0.5f * f32(_e223)));
            let _e227 = texel;
            let _e228 = vec2<i32>(_e227);
            let _e229 = c_1;
            let _e232 = vec3<i32>(_e228.x, _e228.y, _e229);
            let _e238 = textureLoad(shadowMap, vec2<i32>(_e232.x, _e232.y), i32(_e232.z), 0i);
            world_3 = _e238.x;
            let _e240 = texel;
            let _e243 = vec2<i32>((_e240 - vec2(0.5f)));
            let _e244 = c_1;
            let _e248 = edge;
            q_1 = (vec3<i32>(_e243.x, _e243.y, _e244) + vec3<i32>(_e248, 0i, 0i));
            let _e251 = texel;
            f_1 = fract((_e251 - vec2(0.5f)));
            let _e255 = c_1;
            let _e256 = c_1;
            bias_4 = ((1.5f + (f32((_e255 * _e256)) * 2f)) / 8192f);
            let _e262 = q_1;
            param_25 = _e262;
            let _e263 = f_1;
            param_26 = _e263;
            let _e264 = world_3;
            param_27 = _e264;
            let _e266 = p[2u];
            param_28 = _e266;
            let _e267 = bias_4;
            param_29 = _e267;
            let _e268 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e268;
            let _e271 = unnamed.cascadeSplits[3u];
            if (_e271 <= 0f) {
                let _e273 = opaque_1;
                return _e273;
            }
            let _e274 = q_1;
            let _e275 = edge;
            param_30 = (_e274 + vec3<i32>(_e275, 0i, 0i));
            let _e278 = f_1;
            param_31 = _e278;
            let _e279 = world_3;
            param_32 = _e279;
            let _e281 = p[2u];
            param_33 = _e281;
            let _e282 = bias_4;
            param_34 = _e282;
            let _e283 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e283;
            let _e284 = opaque_1;
            param_35 = _e284;
            let _e285 = shell_1;
            param_36 = _e285;
            let _e286 = world_3;
            param_37 = _e286;
            let _e288 = p[2u];
            param_38 = _e288;
            let _e289 = bias_4;
            param_39 = _e289;
            let _e290 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e290;
        } else {
            break;
        }
        continuing {
            let _e291 = c_1;
            c_1 = (_e291 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e160 = (*rgb);
    let _e161 = shadowData_1;
    param_40 = _e161.xyz;
    let _e164 = shadowData_1[3u];
    param_41 = _e164;
    let _e165 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e166 = param_42;
    ignoredCascade = _e166;
    return (_e160 * _e165);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e155 = (*staticLighting);
    return (_e155 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    param_43 = lightmap_slot;
    let _e162 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e162) {
        let _e164 = (*rgb_1);
        return _e164;
    }
    if override_type_3_ {
        let _e165 = (*rgb_1);
        param_44 = _e165;
        let _e166 = frag_tex_coord0_1;
        param_45 = _e166;
        let _e167 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e167;
    }
    if override_type_3_1 {
        let _e168 = (*rgb_1);
        param_46 = _e168;
        let _e169 = frag_tex_coord1_1;
        param_47 = _e169;
        let _e170 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e170;
    }
    if override_type_3_2 {
        let _e171 = (*rgb_1);
        param_48 = _e171;
        let _e172 = frag_tex_coord2_1;
        param_49 = _e172;
        let _e173 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e173;
    }
    let _e174 = (*rgb_1);
    return _e174;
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

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e158 = (*c_2);
    (*c_2) = max(_e158, vec3<f32>(0f, 0f, 0f));
    let _e160 = (*c_2);
    cutoff = (_e160 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e162 = (*c_2);
    lo = (_e162 / vec3(12.92f));
    let _e165 = (*c_2);
    hi = pow(((_e165 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e170 = hi;
    let _e171 = lo;
    let _e172 = cutoff;
    return mix(_e170, _e171, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e172));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e160 = (*role);
    let _e162 = (*role);
    let _e167 = unnamed.packed_indices[(_e160 / 4u)][(_e162 % 4u)];
    let _e170 = (*role);
    let _e172 = (*role);
    let _e177 = unnamed.packed_indices[(_e170 / 4u)][(_e172 % 4u)];
    let _e182 = (*uv);
    let _e183 = textureSample(wired_bindless_images[(_e167 & 4095u)], wired_bindless_samplers[((_e177 >> bitcast<u32>(12i)) & 255u)], _e182);
    c_3 = _e183;
    let _e184 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e184))) == 0i) {
        let _e189 = c_3;
        param_50 = _e189.xyz;
        let _e191 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e191.x;
        c_3[1u] = _e191.y;
        c_3[2u] = _e191.z;
    }
    let _e198 = (*slot);
    if (lightmap_slot == (_e198 + 1i)) {
        let _e201 = c_3;
        param_51 = _e201.xyz;
        let _e203 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e203.x;
        c_3[1u] = _e203.y;
        c_3[2u] = _e203.z;
    }
    let _e210 = c_3;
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
    var phi_1179_: bool;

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
            phi_1179_ = _e487;
            if _e487 {
                let _e488 = d2_;
                let _e490 = (*lamp)[3u];
                let _e492 = (*lamp)[3u];
                phi_1179_ = (_e488 < (_e490 * _e492));
            }
            let _e496 = phi_1179_;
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
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;
    var param_54: vec4<f32>;
    var param_55: vec4<f32>;
    var param_56: f32;
    var param_57: vec4<f32>;
    var param_58: vec4<f32>;
    var param_59: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_60: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_61: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_62: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var sampledColor1_: vec4<f32>;
    var param_66: u32;
    var param_67: vec2<f32>;
    var param_68: i32;
    var sampledColor2_: vec4<f32>;
    var param_69: u32;
    var param_70: vec2<f32>;
    var param_71: i32;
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
    var param_72: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1750_: bool;

    let _e206 = unnamed.fogEyeT[3u];
    if (_e206 > 0f) {
        let _e208 = fog_tex_coord_1;
        let _e210 = unnamed.fogEyeT;
        let _e214 = unnamed.fogEyeT;
        param_52 = _e214.xyz;
        param_53 = (_e208 - _e210.xyz);
        let _e217 = unnamed.fogDistanceVector;
        param_54 = _e217;
        let _e219 = unnamed.fogDepthVector;
        param_55 = _e219;
        let _e222 = unnamed.fogEyeT[3u];
        param_56 = _e222;
        let _e224 = unnamed.fogLamp;
        param_57 = _e224;
        let _e226 = unnamed.fogMaskA;
        param_58 = _e226;
        let _e228 = unnamed.fogMaskB;
        param_59 = _e228;
        let _e229 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59));
        transfer = _e229;
        let _e231 = transfer[0u];
        opacity = (1f - _e231);
        let _e234 = unnamed.fogColor;
        let _e237 = transfer[1u];
        let _e240 = unnamed.fogRgb;
        let _e243 = transfer[2u];
        let _e246 = opacity;
        let _e249 = (((_e234.xyz * _e237) + (_e240.xyz * _e243)) / vec3(max(_e246, 0.000001f)));
        let _e250 = opacity;
        let _e253 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e249.x, _e249.y, _e249.z, (_e250 * _e253));
    } else {
        let _e262 = unnamed.packed_indices[0i][3u];
        let _e268 = unnamed.packed_indices[0i][3u];
        let _e273 = fog_tex_coord_1;
        let _e275 = textureSample(wired_bindless_images[(_e262 & 4095u)], wired_bindless_samplers[((_e268 >> bitcast<u32>(12i)) & 255u)], _e273.xy);
        let _e277 = unnamed.fogColor;
        fog = (_e275 * _e277);
    }
    let _e279 = frag_color0In_1;
    param_60 = _e279.xyz;
    let _e281 = sRGBToLinear_u0028_vf3_u003b((&param_60));
    let _e283 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e281.x, _e281.y, _e281.z, _e283);
    let _e288 = frag_color1In_1;
    param_61 = _e288.xyz;
    let _e290 = sRGBToLinear_u0028_vf3_u003b((&param_61));
    let _e292 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e290.x, _e290.y, _e290.z, _e292);
    let _e297 = frag_color2In_1;
    param_62 = _e297.xyz;
    let _e299 = sRGBToLinear_u0028_vf3_u003b((&param_62));
    let _e301 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e299.x, _e299.y, _e299.z, _e301);
    param_63 = 0u;
    let _e306 = frag_tex_coord0_1;
    param_64 = _e306;
    param_65 = 0i;
    let _e307 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor0_ = _e307;
    param_66 = 1u;
    let _e308 = frag_tex_coord1_1;
    param_67 = _e308;
    param_68 = 1i;
    let _e309 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_66), (&param_67), (&param_68));
    sampledColor1_ = _e309;
    param_69 = 2u;
    let _e310 = frag_tex_coord2_1;
    param_70 = _e310;
    param_71 = 2i;
    let _e311 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_69), (&param_70), (&param_71));
    sampledColor2_ = _e311;
    let _e312 = sampledColor0_;
    let _e313 = frag_color0_;
    color0_ = (_e312 * _e313);
    if override_type_3_5 {
        let _e315 = sampledColor1_;
        let _e316 = frag_color1_;
        color1_ = (_e315 * _e316);
        let _e318 = sampledColor2_;
        let _e319 = frag_color2_;
        color2_ = (_e318 * _e319);
        let _e321 = color0_;
        let _e323 = color1_;
        let _e326 = color2_;
        let _e328 = ((_e321.xyz + _e323.xyz) + _e326.xyz);
        let _e330 = color0_[3u];
        let _e332 = color1_[3u];
        let _e335 = color2_[3u];
        base = vec4<f32>(_e328.x, _e328.y, _e328.z, ((_e330 * _e332) * _e335));
    } else {
        if override_type_3_6 {
            let _e341 = sampledColor1_;
            let _e342 = frag_color1_;
            color1_1 = (_e341 * _e342);
            let _e344 = sampledColor2_;
            let _e345 = frag_color2_;
            color2_1 = (_e344 * _e345);
            let _e348 = color0_[3u];
            let _e349 = color0_;
            color0_ = (_e349 * _e348);
            let _e352 = color1_1[3u];
            let _e353 = color1_1;
            color1_1 = (_e353 * _e352);
            let _e356 = color2_1[3u];
            let _e357 = color2_1;
            color2_1 = (_e357 * _e356);
            let _e359 = color0_;
            let _e361 = color1_1;
            let _e364 = color2_1;
            let _e366 = ((_e359.xyz + _e361.xyz) + _e364.xyz);
            let _e368 = color0_[3u];
            let _e370 = color1_1[3u];
            let _e373 = color2_1[3u];
            base = vec4<f32>(_e366.x, _e366.y, _e366.z, ((_e368 * _e370) * _e373));
        } else {
            if override_type_3_7 {
                let _e379 = sampledColor1_;
                let _e380 = frag_color1_;
                color1_2 = (_e379 * _e380);
                let _e382 = sampledColor2_;
                let _e383 = frag_color2_;
                color2_2 = (_e382 * _e383);
                let _e386 = color0_[3u];
                let _e388 = color0_;
                color0_ = (_e388 * (1f - _e386));
                let _e391 = color1_2[3u];
                let _e393 = color1_2;
                color1_2 = (_e393 * (1f - _e391));
                let _e396 = color2_2[3u];
                let _e398 = color2_2;
                color2_2 = (_e398 * (1f - _e396));
                let _e400 = color0_;
                let _e402 = color1_2;
                let _e405 = color2_2;
                let _e407 = ((_e400.xyz + _e402.xyz) + _e405.xyz);
                let _e409 = color0_[3u];
                let _e411 = color1_2[3u];
                let _e414 = color2_2[3u];
                base = vec4<f32>(_e407.x, _e407.y, _e407.z, ((_e409 * _e411) * _e414));
            } else {
                if override_type_3_8 {
                    let _e420 = sampledColor1_;
                    let _e421 = frag_color1_;
                    color1_3 = (_e420 * _e421);
                    let _e423 = sampledColor2_;
                    let _e424 = frag_color2_;
                    color2_3 = (_e423 * _e424);
                    let _e426 = color0_;
                    let _e427 = color1_3;
                    let _e429 = color1_3[3u];
                    let _e432 = color2_3;
                    let _e434 = color2_3[3u];
                    base = mix(mix(_e426, _e427, vec4(_e429)), _e432, vec4(_e434));
                } else {
                    if override_type_3_9 {
                        let _e437 = sampledColor1_;
                        let _e438 = frag_color1_;
                        color1_4 = (_e437 * _e438);
                        let _e440 = sampledColor2_;
                        let _e441 = frag_color2_;
                        color2_4 = (_e440 * _e441);
                        let _e443 = color2_4;
                        let _e444 = color1_4;
                        let _e445 = color0_;
                        let _e447 = color1_4[3u];
                        let _e451 = color2_4[3u];
                        base = mix(_e443, mix(_e444, _e445, vec4(_e447)), vec4(_e451));
                    } else {
                        if override_type_3_10 {
                            let _e454 = sampledColor1_;
                            let _e455 = frag_color1_;
                            color1_5 = (_e454 * _e455);
                            let _e457 = sampledColor2_;
                            let _e458 = frag_color2_;
                            color2_5 = (_e457 * _e458);
                            let _e460 = color2_5;
                            let _e462 = color2_5[3u];
                            let _e465 = color1_5;
                            let _e467 = color1_5[3u];
                            let _e471 = color0_;
                            base = (((_e460 + vec4(_e462)) * (_e465 + vec4(_e467))) * _e471);
                        } else {
                            let _e473 = sampledColor1_;
                            let _e474 = frag_color1_;
                            color1_6 = (_e473 * _e474);
                            let _e476 = sampledColor2_;
                            let _e477 = frag_color2_;
                            color2_6 = (_e476 * _e477);
                            let _e479 = color0_;
                            let _e481 = color1_6;
                            let _e484 = color2_6;
                            let _e486 = ((_e479.xyz * _e481.xyz) * _e484.xyz);
                            base[0u] = _e486.x;
                            base[1u] = _e486.y;
                            base[2u] = _e486.z;
                            let _e494 = color0_[3u];
                            let _e496 = color1_6[3u];
                            let _e499 = color2_6[3u];
                            base[3u] = ((_e494 * _e496) * _e499);
                        }
                    }
                }
            }
        }
    }
    let _e502 = base;
    param_72 = _e502.xyz;
    let _e504 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_72));
    base[0u] = _e504.x;
    base[1u] = _e504.y;
    base[2u] = _e504.z;
    phi_1750_ = override_type_3_11;
    if override_type_3_11 {
        let _e512 = unnamed.worldLightParams;
        phi_1750_ = any((_e512.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e517 = phi_1750_;
    if _e517 {
        let _e520 = unnamed.worldLightParams[1u];
        wetness = clamp(_e520, 0f, 1f);
        let _e524 = unnamed.worldLightParams[2u];
        frost = clamp(_e524, 0f, 1f);
        let _e526 = base;
        luminance = dot(_e526.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e529 = wetness;
        let _e531 = base;
        let _e533 = (_e531.xyz * mix(1f, 0.82f, _e529));
        base[0u] = _e533.x;
        base[1u] = _e533.y;
        base[2u] = _e533.z;
        let _e540 = base;
        let _e542 = luminance;
        let _e544 = luminance;
        let _e546 = luminance;
        let _e548 = frost;
        let _e551 = mix(_e540.xyz, vec3<f32>((_e542 * 0.88f), (_e544 * 0.94f), _e546), vec3((_e548 * 0.55f)));
        base[0u] = _e551.x;
        base[1u] = _e551.y;
        base[2u] = _e551.z;
    }
    let _e560 = unnamed.materialFactors[0u];
    if (_e560 >= 0f) {
        let _e563 = unnamed.materialBaseColor;
        let _e564 = base;
        base = (_e564 * _e563);
    }
    let _e566 = color0_;
    let _e569 = unnamed.emissionRadiance;
    let _e572 = base;
    let _e574 = (_e572.xyz + (_e566.xyz * _e569.xyz));
    base[0u] = _e574.x;
    base[1u] = _e574.y;
    base[2u] = _e574.z;
    let _e581 = wired_advanced_fog_enabled_u0028_();
    if _e581 {
        let _e582 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e582;
        if override_type_3_12 {
            let _e583 = fogAmount;
            let _e585 = base;
            let _e587 = (_e585.xyz * (1f - _e583));
            base[0u] = _e587.x;
            base[1u] = _e587.y;
            base[2u] = _e587.z;
        } else {
            if override_type_3_13 {
                let _e594 = fogAmount;
                let _e596 = base;
                base = (_e596 * (1f - _e594));
            } else {
                if override_type_3_14 {
                    let _e598 = fogAmount;
                    let _e601 = base[3u];
                    base[3u] = (_e601 * (1f - _e598));
                } else {
                    let _e604 = base;
                    let _e607 = unnamed.advancedFogColorDensity;
                    let _e609 = fogAmount;
                    let _e611 = mix(_e604.xyz, _e607.xyz, vec3(_e609));
                    base[0u] = _e611.x;
                    base[1u] = _e611.y;
                    base[2u] = _e611.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e618 = base;
            let _e621 = fog[3u];
            let _e623 = (_e618.xyz * (1f - _e621));
            base[0u] = _e623.x;
            base[1u] = _e623.y;
            base[2u] = _e623.z;
        } else {
            if override_type_3_16 {
                let _e630 = base;
                let _e632 = fog[3u];
                base = (_e630 * (1f - _e632));
            } else {
                if override_type_3_17 {
                    let _e636 = base[3u];
                    let _e638 = fog[3u];
                    base[3u] = (_e636 * (1f - _e638));
                } else {
                    let _e642 = base;
                    let _e643 = fog;
                    let _e645 = fog[3u];
                    base = mix(_e642, _e643, vec4(_e645));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e649 = base[3u];
        if (_e649 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e651 = base;
            let _e653 = base;
            if (dot(_e651.xyz, _e653.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e657 = base;
    out_color = _e657;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e19 = out_color;
    return _e19;
}
