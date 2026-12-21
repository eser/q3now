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
@id(10) override acff: i32 = 0i;
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_11: bool = (discard_mode == 1i);
override override_type_3_12: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e147 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e147 + 0.5f));
    let _e152 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e154 = fogType;
    let _e157 = fogType;
    return (((_e152 > 0.5f) && (_e154 >= 1i)) && (_e157 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e147 = wired_advanced_fog_enabled_u0028_();
    if !(_e147) {
        return 0f;
    }
    let _e150 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e150, 0.000001f));
    let _e155 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e155 + 0.5f));
    let _e158 = fogType_1;
    if (_e158 == 1i) {
        let _e162 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e162 <= 0f) {
            return 0f;
        }
        let _e164 = viewDepth;
        let _e167 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e164 / _e167), 0f, 1f);
    }
    let _e172 = unnamed.advancedFogColorDensity[3u];
    let _e174 = viewDepth;
    opticalDepth = (max(_e172, 0f) * _e174);
    let _e176 = fogType_1;
    if (_e176 == 2i) {
        let _e178 = opticalDepth;
        return clamp((1f - exp(-(_e178))), 0f, 1f);
    }
    let _e183 = opticalDepth;
    let _e184 = opticalDepth;
    return clamp((1f - exp(-((_e183 * _e184)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e151 = (*worldDepth);
    let _e152 = (*receiver);
    let _e153 = (*bias);
    world = select(1f, 0.88f, (_e151 < (_e152 - _e153)));
    let _e157 = world;
    let _e158 = (*shell);
    let _e159 = world;
    filtered = (_e157 + ((_e158 - _e159) * 0.35f));
    let _e163 = (*opaque);
    let _e164 = filtered;
    let _e166 = (*opaque);
    let _e167 = filtered;
    return select(_e167, _e166, (_e163 < _e164));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_368_: bool;

    let _e151 = (*receiver_1);
    let _e152 = (*bias_1);
    z = (_e151 - _e152);
    let _e154 = (*worldDepth_1);
    let _e155 = z;
    world_1 = select(1f, 0.88f, (_e154 < _e155));
    let _e158 = (*modelDepth);
    let _e159 = z;
    let _e160 = (_e158 >= _e159);
    phi_368_ = _e160;
    if !(_e160) {
        let _e162 = (*worldDepth_1);
        let _e163 = (*modelDepth);
        let _e165 = (*worldDepth_1);
        let _e166 = z;
        phi_368_ = ((_e162 > _e163) && (_e165 < _e166));
    }
    let _e170 = phi_368_;
    if _e170 {
        let _e171 = world_1;
        return _e171;
    }
    let _e172 = (*receiver_1);
    let _e173 = (*modelDepth);
    gap = ((_e172 - _e173) * 8192f);
    let _e176 = world_1;
    let _e177 = gap;
    return (_e176 * (0.48f + (0.52f * smoothstep(80f, 112f, _e177))));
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

    let _e180 = (*receiver_2);
    let _e181 = (*bias_2);
    z_1 = (_e180 - _e181);
    let _e183 = (*d00_);
    let _e184 = z_1;
    let _e186 = (*d10_);
    let _e187 = z_1;
    let _e190 = (*d01_);
    let _e191 = z_1;
    let _e194 = (*d11_);
    let _e195 = z_1;
    if ((((_e183 >= _e184) && (_e186 >= _e187)) && (_e190 >= _e191)) && (_e194 >= _e195)) {
        let _e198 = (*worldDepth_2);
        let _e199 = z_1;
        return select(1f, 0.88f, (_e198 < _e199));
    }
    let _e202 = (*worldDepth_2);
    param = _e202;
    let _e203 = (*d00_);
    param_1 = _e203;
    let _e204 = (*receiver_2);
    param_2 = _e204;
    let _e205 = (*bias_2);
    param_3 = _e205;
    let _e206 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e206;
    let _e207 = (*worldDepth_2);
    param_4 = _e207;
    let _e208 = (*d10_);
    param_5 = _e208;
    let _e209 = (*receiver_2);
    param_6 = _e209;
    let _e210 = (*bias_2);
    param_7 = _e210;
    let _e211 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e211;
    let _e212 = (*worldDepth_2);
    param_8 = _e212;
    let _e213 = (*d01_);
    param_9 = _e213;
    let _e214 = (*receiver_2);
    param_10 = _e214;
    let _e215 = (*bias_2);
    param_11 = _e215;
    let _e216 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e216;
    let _e217 = (*worldDepth_2);
    param_12 = _e217;
    let _e218 = (*d11_);
    param_13 = _e218;
    let _e219 = (*receiver_2);
    param_14 = _e219;
    let _e220 = (*bias_2);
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
    let _e233 = c;
    let _e234 = d;
    let _e235 = c;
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
    let _e260 = c;
    let _e261 = c;
    let _e263 = d;
    let _e264 = d;
    let _e266 = c;
    let _e267 = c;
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

    let _e158 = (*q);
    let _e164 = textureLoad(shadowMap, vec2<i32>(_e158.x, _e158.y), i32(_e158.z), 0i);
    let _e165 = (*q);
    let _e166 = (_e165 + vec3<i32>(1i, 0i, 0i));
    let _e172 = textureLoad(shadowMap, vec2<i32>(_e166.x, _e166.y), i32(_e166.z), 0i);
    let _e173 = (*q);
    let _e174 = (_e173 + vec3<i32>(0i, 1i, 0i));
    let _e180 = textureLoad(shadowMap, vec2<i32>(_e174.x, _e174.y), i32(_e174.z), 0i);
    let _e181 = (*q);
    let _e182 = (_e181 + vec3<i32>(1i, 1i, 0i));
    let _e188 = textureLoad(shadowMap, vec2<i32>(_e182.x, _e182.y), i32(_e182.z), 0i);
    let _e189 = (*world_2);
    param_16 = _e189;
    param_17 = _e164.x;
    param_18 = _e172.x;
    param_19 = _e180.x;
    param_20 = _e188.x;
    let _e195 = (*f)[0u];
    param_21 = _e195;
    let _e197 = (*f)[1u];
    param_22 = _e197;
    let _e198 = (*z_2);
    param_23 = _e198;
    let _e199 = (*bias_3);
    param_24 = _e199;
    let _e200 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e200;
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
        let _e172 = c_1;
        if (_e172 < 3i) {
            let _e174 = c_1;
            let _e177 = unnamed.cascadeMVP[_e174];
            let _e178 = (*worldPos);
            p = (_e177 * vec4<f32>(_e178.x, _e178.y, _e178.z, 1f)).xyz;
            let _e186 = p[0u];
            let _e189 = p[1u];
            let _e192 = (max(abs(_e186), abs(_e189)) >= 0.99f);
            phi_642_ = _e192;
            if !(_e192) {
                let _e195 = p[2u];
                phi_642_ = (_e195 <= 0f);
            }
            let _e198 = phi_642_;
            phi_649_ = _e198;
            if !(_e198) {
                let _e201 = p[2u];
                phi_649_ = (_e201 >= 1f);
            }
            let _e204 = phi_649_;
            if _e204 {
                continue;
            }
            let _e205 = c_1;
            (*outCascade) = _e205;
            let _e206 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e206).y;
            let _e209 = p;
            let _e213 = edge;
            texel = ((_e209.xy + vec2(1f)) * (0.5f * f32(_e213)));
            let _e217 = texel;
            let _e218 = vec2<i32>(_e217);
            let _e219 = c_1;
            let _e222 = vec3<i32>(_e218.x, _e218.y, _e219);
            let _e228 = textureLoad(shadowMap, vec2<i32>(_e222.x, _e222.y), i32(_e222.z), 0i);
            world_3 = _e228.x;
            let _e230 = texel;
            let _e233 = vec2<i32>((_e230 - vec2(0.5f)));
            let _e234 = c_1;
            let _e238 = edge;
            q_1 = (vec3<i32>(_e233.x, _e233.y, _e234) + vec3<i32>(_e238, 0i, 0i));
            let _e241 = texel;
            f_1 = fract((_e241 - vec2(0.5f)));
            let _e245 = c_1;
            let _e246 = c_1;
            bias_4 = ((1.5f + (f32((_e245 * _e246)) * 2f)) / 8192f);
            let _e252 = q_1;
            param_25 = _e252;
            let _e253 = f_1;
            param_26 = _e253;
            let _e254 = world_3;
            param_27 = _e254;
            let _e256 = p[2u];
            param_28 = _e256;
            let _e257 = bias_4;
            param_29 = _e257;
            let _e258 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e258;
            let _e261 = unnamed.cascadeSplits[3u];
            if (_e261 <= 0f) {
                let _e263 = opaque_1;
                return _e263;
            }
            let _e264 = q_1;
            let _e265 = edge;
            param_30 = (_e264 + vec3<i32>(_e265, 0i, 0i));
            let _e268 = f_1;
            param_31 = _e268;
            let _e269 = world_3;
            param_32 = _e269;
            let _e271 = p[2u];
            param_33 = _e271;
            let _e272 = bias_4;
            param_34 = _e272;
            let _e273 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e273;
            let _e274 = opaque_1;
            param_35 = _e274;
            let _e275 = shell_1;
            param_36 = _e275;
            let _e276 = world_3;
            param_37 = _e276;
            let _e278 = p[2u];
            param_38 = _e278;
            let _e279 = bias_4;
            param_39 = _e279;
            let _e280 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e280;
        } else {
            break;
        }
        continuing {
            let _e281 = c_1;
            c_1 = (_e281 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e150 = (*rgb);
    let _e151 = shadowData_1;
    param_40 = _e151.xyz;
    let _e154 = shadowData_1[3u];
    param_41 = _e154;
    let _e155 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e156 = param_42;
    ignoredCascade = _e156;
    return (_e150 * _e155);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e145 = (*staticLighting);
    return (_e145 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e150 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e150) {
        let _e152 = (*rgb_1);
        return _e152;
    }
    if override_type_3_ {
        let _e153 = (*rgb_1);
        param_44 = _e153;
        let _e154 = frag_tex_coord0_1;
        param_45 = _e154;
        let _e155 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e155;
    }
    if override_type_3_1 {
        let _e156 = (*rgb_1);
        param_46 = _e156;
        let _e157 = frag_tex_coord1_1;
        param_47 = _e157;
        let _e158 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e158;
    }
    let _e159 = (*rgb_1);
    return _e159;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e147 = (*rgb_2);
    let _e150 = unnamed.worldLightParams[0u];
    boosted = (_e147 * _e150);
    let _e153 = boosted[0u];
    let _e155 = boosted[1u];
    let _e157 = boosted[2u];
    peak = max(_e153, max(_e155, _e157));
    let _e160 = peak;
    if (_e160 > 1f) {
        let _e162 = peak;
        let _e163 = boosted;
        boosted = (_e163 / vec3(_e162));
    }
    let _e166 = boosted;
    return _e166;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e148 = (*c_2);
    (*c_2) = max(_e148, vec3<f32>(0f, 0f, 0f));
    let _e150 = (*c_2);
    cutoff = (_e150 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e152 = (*c_2);
    lo = (_e152 / vec3(12.92f));
    let _e155 = (*c_2);
    hi = pow(((_e155 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e160 = hi;
    let _e161 = lo;
    let _e162 = cutoff;
    return mix(_e160, _e161, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e162));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e150 = (*role);
    let _e152 = (*role);
    let _e157 = unnamed.packed_indices[(_e150 / 4u)][(_e152 % 4u)];
    let _e160 = (*role);
    let _e162 = (*role);
    let _e167 = unnamed.packed_indices[(_e160 / 4u)][(_e162 % 4u)];
    let _e172 = (*uv);
    let _e173 = textureSample(wired_bindless_images[(_e157 & 4095u)], wired_bindless_samplers[((_e167 >> bitcast<u32>(12i)) & 255u)], _e172);
    c_3 = _e173;
    let _e174 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e174))) == 0i) {
        let _e179 = c_3;
        param_48 = _e179.xyz;
        let _e181 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e181.x;
        c_3[1u] = _e181.y;
        c_3[2u] = _e181.z;
    }
    let _e188 = (*slot);
    if (lightmap_slot == (_e188 + 1i)) {
        let _e191 = c_3;
        param_49 = _e191.xyz;
        let _e193 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e193.x;
        c_3[1u] = _e193.y;
        c_3[2u] = _e193.z;
    }
    let _e200 = c_3;
    return _e200;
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
    var phi_1169_: bool;

    let _e212 = (*lower);
    lo_1 = _e212.xyz;
    let _e214 = (*upper);
    hi_1 = _e214.xyz;
    let _e216 = (*ray);
    let _e219 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e216)) / max(abs(_e219), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e223 = lo_1;
    let _e224 = (*eye);
    let _e226 = inv;
    a_1 = ((_e223 - _e224) * _e226);
    let _e228 = hi_1;
    let _e229 = (*eye);
    let _e231 = inv;
    b_1 = ((_e228 - _e229) * _e231);
    let _e233 = a_1;
    let _e234 = b_1;
    nearT = min(_e233, _e234);
    let _e236 = a_1;
    let _e237 = b_1;
    farT = max(_e236, _e237);
    let _e240 = nearT[0u];
    let _e242 = nearT[1u];
    let _e244 = nearT[2u];
    enter = max(0f, max(_e240, max(_e242, _e244)));
    let _e249 = farT[0u];
    let _e251 = farT[1u];
    let _e253 = farT[2u];
    leave = min(1f, min(_e249, min(_e251, _e253)));
    let _e257 = leave;
    let _e258 = enter;
    if (_e257 <= _e258) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e261 = (*lower)[3u];
    let _e263 = scale;
    p_1 = floor((vec4(_e261) / _e263));
    let _e267 = (*upper)[3u];
    let _e269 = scale;
    q_2 = floor((vec4(_e267) / _e269));
    let _e272 = p_1;
    let _e273 = p_1;
    p_1 = ((_e272 - (floor((_e273 / vec4(64f))) * 64f)) / vec4(63f));
    let _e281 = q_2;
    let _e282 = q_2;
    q_2 = ((_e281 - (floor((_e282 / vec4(64f))) * 64f)) / vec4(63f));
    let _e290 = hi_1;
    let _e291 = lo_1;
    extent = ((_e290 - _e291) + vec3<f32>(0f, 0f, 128f));
    let _e294 = lo_1;
    let _e295 = p_1;
    let _e297 = extent;
    lightA = (_e294 + (_e295.xyz * _e297));
    let _e300 = lo_1;
    let _e301 = q_2;
    let _e303 = extent;
    lightB = (_e300 + (_e301.xyz * _e303));
    let _e307 = hi_1[2u];
    let _e309 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e307 - _e309) * 0.4f)));
    let _e314 = (*ray);
    distanceToSurface = max(length(_e314), 0.0001f);
    let _e317 = (*ray);
    let _e318 = distanceToSurface;
    direction = (_e317 / vec3(_e318));
    let _e321 = leave;
    let _e322 = enter;
    strideT = ((_e321 - _e322) * 0.25f);
    let _e325 = distanceToSurface;
    let _e326 = strideT;
    let _e328 = (*extinction);
    stepStops = ((_e325 * _e326) * _e328);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e330 = lo_1;
    let _e331 = (*lamp);
    let _e334 = (*lamp)[3u];
    gridLo = max(_e330, (_e331.xyz - vec3(_e334)));
    let _e338 = hi_1;
    let _e339 = (*lamp);
    let _e342 = (*lamp)[3u];
    gridHi = min(_e338, (_e339.xyz + vec3(_e342)));
    let _e346 = gridHi;
    let _e347 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e346 - _e347), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e351 = i;
        if (_e351 < 4i) {
            let _e353 = (*eye);
            let _e354 = (*ray);
            let _e355 = enter;
            let _e356 = i;
            let _e359 = strideT;
            pos = (_e353 + (_e354 * (_e355 + ((f32(_e356) + 0.5f) * _e359))));
            let _e365 = hi_1[2u];
            let _e367 = pos[2u];
            height = max((_e365 - _e367), 0f);
            let _e370 = pos;
            fold = sin(dot(_e370, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e373 = fold;
            let _e374 = pos;
            let _e376 = fold;
            strata = (_e373 * sin((dot(_e374, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e376)));
            let _e380 = height;
            let _e381 = strata;
            layer = max(0f, (_e380 * (1f + (0.32f * _e381))));
            let _e386 = edge_1;
            let _e387 = layer;
            let _e389 = height;
            let _e395 = strata;
            density = ((smoothstep(0f, _e386, _e387) * (0.78f + (0.42f * min((_e389 / 64f), 1f)))) * (1f + (0.22f * _e395)));
            let _e399 = transmission;
            let _e400 = stepStops;
            let _e402 = density;
            nextT = (_e399 * exp2((-(_e400) * _e402)));
            let _e406 = lightA;
            let _e407 = pos;
            da = (_e406 - _e407);
            let _e409 = lightB;
            let _e410 = pos;
            db = (_e409 - _e410);
            let _e412 = da;
            let _e413 = da;
            fallA = (16384f / (16384f + dot(_e412, _e413)));
            let _e417 = db;
            let _e418 = db;
            fallB = (16384f / (16384f + dot(_e417, _e418)));
            let _e423 = p_1[3u];
            let _e424 = fallA;
            let _e426 = direction;
            let _e427 = da;
            let _e430 = fallA;
            let _e437 = q_2[3u];
            let _e438 = fallB;
            let _e440 = direction;
            let _e441 = db;
            let _e444 = fallB;
            direct = (((_e423 * _e424) * (1f + (((0.65f * dot(_e426, _e427)) * sqrt(_e430)) / 128f))) + ((_e437 * _e438) * (1f + (((0.65f * dot(_e440, _e441)) * sqrt(_e444)) / 128f))));
            let _e452 = p_1[3u];
            let _e454 = q_2[3u];
            let _e458 = direct;
            source = ((1f - (0.12f * max(_e452, _e454))) + (1.1f * _e458));
            let _e461 = transmission;
            let _e462 = nextT;
            let _e464 = source;
            let _e466 = scatter;
            scatter = (_e466 + ((_e461 - _e462) * _e464));
            let _e468 = (*lamp);
            let _e470 = pos;
            toLamp = (_e468.xyz - _e470);
            let _e472 = toLamp;
            let _e473 = toLamp;
            d2_ = dot(_e472, _e473);
            let _e476 = (*lamp)[3u];
            let _e477 = (_e476 > 0f);
            phi_1169_ = _e477;
            if _e477 {
                let _e478 = d2_;
                let _e480 = (*lamp)[3u];
                let _e482 = (*lamp)[3u];
                phi_1169_ = (_e478 < (_e480 * _e482));
            }
            let _e486 = phi_1169_;
            if _e486 {
                let _e487 = pos;
                let _e488 = gridLo;
                let _e490 = gridScale;
                uv_1 = clamp((((_e487 - _e488) * _e490) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e494 = uv_1;
                cell = min(floor(_e494), vec3<f32>(6f, 6f, 1f));
                let _e497 = uv_1;
                let _e498 = cell;
                w = (_e497 - _e498);
                let _e501 = cell[0u];
                x_1 = i32(_e501);
                let _e503 = x_1;
                if (_e503 < 4i) {
                    let _e505 = x_1;
                    let _e508 = (*maskA)[(_e505 & 3i)];
                    local = _e508;
                } else {
                    let _e509 = x_1;
                    let _e512 = (*maskB)[(_e509 & 3i)];
                    local = _e512;
                }
                let _e513 = local;
                a0_ = _e513;
                let _e514 = x_1;
                if (_e514 < 3i) {
                    let _e516 = x_1;
                    let _e520 = (*maskA)[((_e516 + 1i) & 3i)];
                    local_1 = _e520;
                } else {
                    let _e521 = x_1;
                    let _e525 = (*maskB)[((_e521 + 1i) & 3i)];
                    local_1 = _e525;
                }
                let _e526 = local_1;
                a1_ = _e526;
                let _e527 = a0_;
                let _e528 = a1_;
                let _e529 = a0_;
                let _e530 = a1_;
                let _e533 = cell[1u];
                let _e536 = cell[2u];
                packedBits = ((vec4<f32>(_e527, _e528, _e529, _e530) * exp2((-(_e533) - (8f * _e536)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e542 = packedBits;
                bits = floor(_e542);
                let _e544 = bits;
                shifted = floor((_e544 * 0.5f));
                let _e547 = bits;
                let _e548 = shifted;
                let _e551 = shifted;
                let _e552 = shifted;
                let _e558 = w[1u];
                vis = mix((_e547 - (_e548 * 2f)), (_e551 - (floor((_e552 * 0.5f)) * 2f)), vec4(_e558));
                let _e561 = vis;
                let _e563 = vis;
                let _e566 = w[0u];
                slices = mix(_e561.xz, _e563.yw, vec2(_e566));
                let _e570 = slices[0u];
                let _e572 = slices[1u];
                let _e574 = w[2u];
                visibility = mix(_e570, _e572, _e574);
                let _e576 = d2_;
                let _e578 = (*lamp)[3u];
                let _e580 = (*lamp)[3u];
                radial = (1f - (_e576 / (_e578 * _e580)));
                let _e584 = direction;
                let _e585 = toLamp;
                let _e587 = d2_;
                mu = (dot(_e584, _e585) / sqrt((_e587 + 64f)));
                let _e591 = mu;
                denom = (1.2025f - (0.9f * _e591));
                let _e594 = denom;
                let _e595 = denom;
                phase = (0.7975f / (_e594 * sqrt(_e595)));
                let _e599 = transmission;
                let _e600 = nextT;
                let _e602 = visibility;
                let _e604 = radial;
                let _e606 = radial;
                let _e608 = phase;
                let _e610 = shaft;
                shaft = (_e610 + (((((_e599 - _e600) * _e602) * _e604) * _e606) * _e608));
            }
            let _e612 = nextT;
            transmission = _e612;
            continue;
        } else {
            break;
        }
        continuing {
            let _e613 = i;
            i = (_e613 + 1i);
        }
    }
    let _e615 = transmission;
    let _e616 = scatter;
    let _e617 = shaft;
    return vec3<f32>(_e615, _e616, _e617);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;
    var param_52: vec4<f32>;
    var param_53: vec4<f32>;
    var param_54: f32;
    var param_55: vec4<f32>;
    var param_56: vec4<f32>;
    var param_57: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_58: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_59: u32;
    var param_60: vec2<f32>;
    var param_61: i32;
    var sampledColor1_: vec4<f32>;
    var param_62: u32;
    var param_63: vec2<f32>;
    var param_64: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_65: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1544_: bool;

    let _e177 = unnamed.fogEyeT[3u];
    if (_e177 > 0f) {
        let _e179 = fog_tex_coord_1;
        let _e181 = unnamed.fogEyeT;
        let _e185 = unnamed.fogEyeT;
        param_50 = _e185.xyz;
        param_51 = (_e179 - _e181.xyz);
        let _e188 = unnamed.fogDistanceVector;
        param_52 = _e188;
        let _e190 = unnamed.fogDepthVector;
        param_53 = _e190;
        let _e193 = unnamed.fogEyeT[3u];
        param_54 = _e193;
        let _e195 = unnamed.fogLamp;
        param_55 = _e195;
        let _e197 = unnamed.fogMaskA;
        param_56 = _e197;
        let _e199 = unnamed.fogMaskB;
        param_57 = _e199;
        let _e200 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57));
        transfer = _e200;
        let _e202 = transfer[0u];
        opacity = (1f - _e202);
        let _e205 = unnamed.fogColor;
        let _e208 = transfer[1u];
        let _e211 = unnamed.fogRgb;
        let _e214 = transfer[2u];
        let _e217 = opacity;
        let _e220 = (((_e205.xyz * _e208) + (_e211.xyz * _e214)) / vec3(max(_e217, 0.000001f)));
        let _e221 = opacity;
        let _e224 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e220.x, _e220.y, _e220.z, (_e221 * _e224));
    } else {
        let _e233 = unnamed.packed_indices[0i][3u];
        let _e239 = unnamed.packed_indices[0i][3u];
        let _e244 = fog_tex_coord_1;
        let _e246 = textureSample(wired_bindless_images[(_e233 & 4095u)], wired_bindless_samplers[((_e239 >> bitcast<u32>(12i)) & 255u)], _e244.xy);
        let _e248 = unnamed.fogColor;
        fog = (_e246 * _e248);
    }
    let _e250 = frag_color0In_1;
    param_58 = _e250.xyz;
    let _e252 = sRGBToLinear_u0028_vf3_u003b((&param_58));
    let _e254 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e252.x, _e252.y, _e252.z, _e254);
    param_59 = 0u;
    let _e259 = frag_tex_coord0_1;
    param_60 = _e259;
    param_61 = 0i;
    let _e260 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_59), (&param_60), (&param_61));
    sampledColor0_ = _e260;
    param_62 = 1u;
    let _e261 = frag_tex_coord1_1;
    param_63 = _e261;
    param_64 = 1i;
    let _e262 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_62), (&param_63), (&param_64));
    sampledColor1_ = _e262;
    let _e263 = sampledColor0_;
    let _e264 = frag_color0_;
    color0_ = (_e263 * _e264);
    if override_type_3_2 {
        let _e266 = sampledColor1_;
        color1_ = _e266;
        let _e267 = color0_;
        let _e269 = color1_;
        let _e271 = (_e267.xyz + _e269.xyz);
        let _e273 = color0_[3u];
        let _e275 = color1_[3u];
        base = vec4<f32>(_e271.x, _e271.y, _e271.z, (_e273 * _e275));
    } else {
        if override_type_3_3 {
            let _e281 = sampledColor1_;
            let _e282 = frag_color0_;
            color1_1 = (_e281 * _e282);
            let _e284 = color0_;
            let _e286 = color1_1;
            let _e288 = (_e284.xyz + _e286.xyz);
            let _e290 = color0_[3u];
            let _e292 = color1_1[3u];
            base = vec4<f32>(_e288.x, _e288.y, _e288.z, (_e290 * _e292));
        } else {
            let _e298 = sampledColor1_;
            color1_2 = _e298;
            let _e299 = color0_;
            let _e301 = color1_2;
            let _e303 = (_e299.xyz * _e301.xyz);
            base[0u] = _e303.x;
            base[1u] = _e303.y;
            base[2u] = _e303.z;
            let _e311 = color0_[3u];
            let _e313 = color1_2[3u];
            base[3u] = (_e311 * _e313);
        }
    }
    let _e316 = base;
    param_65 = _e316.xyz;
    let _e318 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_65));
    base[0u] = _e318.x;
    base[1u] = _e318.y;
    base[2u] = _e318.z;
    phi_1544_ = override_type_3_4;
    if override_type_3_4 {
        let _e326 = unnamed.worldLightParams;
        phi_1544_ = any((_e326.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e331 = phi_1544_;
    if _e331 {
        let _e334 = unnamed.worldLightParams[1u];
        wetness = clamp(_e334, 0f, 1f);
        let _e338 = unnamed.worldLightParams[2u];
        frost = clamp(_e338, 0f, 1f);
        let _e340 = base;
        luminance = dot(_e340.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e343 = wetness;
        let _e345 = base;
        let _e347 = (_e345.xyz * mix(1f, 0.82f, _e343));
        base[0u] = _e347.x;
        base[1u] = _e347.y;
        base[2u] = _e347.z;
        let _e354 = base;
        let _e356 = luminance;
        let _e358 = luminance;
        let _e360 = luminance;
        let _e362 = frost;
        let _e365 = mix(_e354.xyz, vec3<f32>((_e356 * 0.88f), (_e358 * 0.94f), _e360), vec3((_e362 * 0.55f)));
        base[0u] = _e365.x;
        base[1u] = _e365.y;
        base[2u] = _e365.z;
    }
    let _e374 = unnamed.materialFactors[0u];
    if (_e374 >= 0f) {
        let _e377 = unnamed.materialBaseColor;
        let _e378 = base;
        base = (_e378 * _e377);
    }
    let _e380 = color0_;
    let _e383 = unnamed.emissionRadiance;
    let _e386 = base;
    let _e388 = (_e386.xyz + (_e380.xyz * _e383.xyz));
    base[0u] = _e388.x;
    base[1u] = _e388.y;
    base[2u] = _e388.z;
    let _e395 = wired_advanced_fog_enabled_u0028_();
    if _e395 {
        let _e396 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e396;
        if override_type_3_5 {
            let _e397 = fogAmount;
            let _e399 = base;
            let _e401 = (_e399.xyz * (1f - _e397));
            base[0u] = _e401.x;
            base[1u] = _e401.y;
            base[2u] = _e401.z;
        } else {
            if override_type_3_6 {
                let _e408 = fogAmount;
                let _e410 = base;
                base = (_e410 * (1f - _e408));
            } else {
                if override_type_3_7 {
                    let _e412 = fogAmount;
                    let _e415 = base[3u];
                    base[3u] = (_e415 * (1f - _e412));
                } else {
                    let _e418 = base;
                    let _e421 = unnamed.advancedFogColorDensity;
                    let _e423 = fogAmount;
                    let _e425 = mix(_e418.xyz, _e421.xyz, vec3(_e423));
                    base[0u] = _e425.x;
                    base[1u] = _e425.y;
                    base[2u] = _e425.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e432 = base;
            let _e435 = fog[3u];
            let _e437 = (_e432.xyz * (1f - _e435));
            base[0u] = _e437.x;
            base[1u] = _e437.y;
            base[2u] = _e437.z;
        } else {
            if override_type_3_9 {
                let _e444 = base;
                let _e446 = fog[3u];
                base = (_e444 * (1f - _e446));
            } else {
                if override_type_3_10 {
                    let _e450 = base[3u];
                    let _e452 = fog[3u];
                    base[3u] = (_e450 * (1f - _e452));
                } else {
                    let _e456 = base;
                    let _e457 = fog;
                    let _e459 = fog[3u];
                    base = mix(_e456, _e457, vec4(_e459));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e463 = base[3u];
        if (_e463 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e465 = base;
            let _e467 = base;
            if (dot(_e465.xyz, _e467.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e471 = base;
    out_color = _e471;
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
