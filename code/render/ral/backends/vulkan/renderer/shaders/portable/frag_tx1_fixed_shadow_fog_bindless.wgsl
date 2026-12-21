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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e148 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e148 + 0.5f));
    let _e153 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e155 = fogType;
    let _e158 = fogType;
    return (((_e153 > 0.5f) && (_e155 >= 1i)) && (_e158 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e148 = wired_advanced_fog_enabled_u0028_();
    if !(_e148) {
        return 0f;
    }
    let _e151 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e151, 0.000001f));
    let _e156 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e156 + 0.5f));
    let _e159 = fogType_1;
    if (_e159 == 1i) {
        let _e163 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e163 <= 0f) {
            return 0f;
        }
        let _e165 = viewDepth;
        let _e168 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e165 / _e168), 0f, 1f);
    }
    let _e173 = unnamed.advancedFogColorDensity[3u];
    let _e175 = viewDepth;
    opticalDepth = (max(_e173, 0f) * _e175);
    let _e177 = fogType_1;
    if (_e177 == 2i) {
        let _e179 = opticalDepth;
        return clamp((1f - exp(-(_e179))), 0f, 1f);
    }
    let _e184 = opticalDepth;
    let _e185 = opticalDepth;
    return clamp((1f - exp(-((_e184 * _e185)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e152 = (*worldDepth);
    let _e153 = (*receiver);
    let _e154 = (*bias);
    world = select(1f, 0.88f, (_e152 < (_e153 - _e154)));
    let _e158 = world;
    let _e159 = (*shell);
    let _e160 = world;
    filtered = (_e158 + ((_e159 - _e160) * 0.35f));
    let _e164 = (*opaque);
    let _e165 = filtered;
    let _e167 = (*opaque);
    let _e168 = filtered;
    return select(_e168, _e167, (_e164 < _e165));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_368_: bool;

    let _e152 = (*receiver_1);
    let _e153 = (*bias_1);
    z = (_e152 - _e153);
    let _e155 = (*worldDepth_1);
    let _e156 = z;
    world_1 = select(1f, 0.88f, (_e155 < _e156));
    let _e159 = (*modelDepth);
    let _e160 = z;
    let _e161 = (_e159 >= _e160);
    phi_368_ = _e161;
    if !(_e161) {
        let _e163 = (*worldDepth_1);
        let _e164 = (*modelDepth);
        let _e166 = (*worldDepth_1);
        let _e167 = z;
        phi_368_ = ((_e163 > _e164) && (_e166 < _e167));
    }
    let _e171 = phi_368_;
    if _e171 {
        let _e172 = world_1;
        return _e172;
    }
    let _e173 = (*receiver_1);
    let _e174 = (*modelDepth);
    gap = ((_e173 - _e174) * 8192f);
    let _e177 = world_1;
    let _e178 = gap;
    return (_e177 * (0.48f + (0.52f * smoothstep(80f, 112f, _e178))));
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

    let _e181 = (*receiver_2);
    let _e182 = (*bias_2);
    z_1 = (_e181 - _e182);
    let _e184 = (*d00_);
    let _e185 = z_1;
    let _e187 = (*d10_);
    let _e188 = z_1;
    let _e191 = (*d01_);
    let _e192 = z_1;
    let _e195 = (*d11_);
    let _e196 = z_1;
    if ((((_e184 >= _e185) && (_e187 >= _e188)) && (_e191 >= _e192)) && (_e195 >= _e196)) {
        let _e199 = (*worldDepth_2);
        let _e200 = z_1;
        return select(1f, 0.88f, (_e199 < _e200));
    }
    let _e203 = (*worldDepth_2);
    param = _e203;
    let _e204 = (*d00_);
    param_1 = _e204;
    let _e205 = (*receiver_2);
    param_2 = _e205;
    let _e206 = (*bias_2);
    param_3 = _e206;
    let _e207 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e207;
    let _e208 = (*worldDepth_2);
    param_4 = _e208;
    let _e209 = (*d10_);
    param_5 = _e209;
    let _e210 = (*receiver_2);
    param_6 = _e210;
    let _e211 = (*bias_2);
    param_7 = _e211;
    let _e212 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e212;
    let _e213 = (*worldDepth_2);
    param_8 = _e213;
    let _e214 = (*d01_);
    param_9 = _e214;
    let _e215 = (*receiver_2);
    param_10 = _e215;
    let _e216 = (*bias_2);
    param_11 = _e216;
    let _e217 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e217;
    let _e218 = (*worldDepth_2);
    param_12 = _e218;
    let _e219 = (*d11_);
    param_13 = _e219;
    let _e220 = (*receiver_2);
    param_14 = _e220;
    let _e221 = (*bias_2);
    param_15 = _e221;
    let _e222 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e222;
    let _e223 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e223);
    let _e225 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e225);
    let _e227 = a;
    let _e228 = b;
    let _e229 = a;
    let _e231 = (*x);
    row0_ = (_e227 + ((_e228 - _e229) * _e231));
    let _e234 = c;
    let _e235 = d;
    let _e236 = c;
    let _e238 = (*x);
    row1_ = (_e234 + ((_e235 - _e236) * _e238));
    let _e241 = row0_;
    let _e242 = row1_;
    let _e243 = row0_;
    let _e245 = (*y);
    mean = (_e241 + ((_e242 - _e243) * _e245));
    let _e248 = a;
    let _e249 = a;
    let _e251 = b;
    let _e252 = b;
    let _e254 = a;
    let _e255 = a;
    let _e258 = (*x);
    sq0_ = ((_e248 * _e249) + (((_e251 * _e252) - (_e254 * _e255)) * _e258));
    let _e261 = c;
    let _e262 = c;
    let _e264 = d;
    let _e265 = d;
    let _e267 = c;
    let _e268 = c;
    let _e271 = (*x);
    sq1_ = ((_e261 * _e262) + (((_e264 * _e265) - (_e267 * _e268)) * _e271));
    let _e274 = sq0_;
    let _e275 = sq1_;
    let _e276 = sq0_;
    let _e278 = (*y);
    let _e281 = mean;
    let _e282 = mean;
    variance = ((_e274 + ((_e275 - _e276) * _e278)) - (_e281 * _e282));
    let _e285 = mean;
    let _e286 = variance;
    return (_e285 - (1.75f * _e286));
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

    let _e159 = (*q);
    let _e165 = textureLoad(shadowMap, vec2<i32>(_e159.x, _e159.y), i32(_e159.z), 0i);
    let _e166 = (*q);
    let _e167 = (_e166 + vec3<i32>(1i, 0i, 0i));
    let _e173 = textureLoad(shadowMap, vec2<i32>(_e167.x, _e167.y), i32(_e167.z), 0i);
    let _e174 = (*q);
    let _e175 = (_e174 + vec3<i32>(0i, 1i, 0i));
    let _e181 = textureLoad(shadowMap, vec2<i32>(_e175.x, _e175.y), i32(_e175.z), 0i);
    let _e182 = (*q);
    let _e183 = (_e182 + vec3<i32>(1i, 1i, 0i));
    let _e189 = textureLoad(shadowMap, vec2<i32>(_e183.x, _e183.y), i32(_e183.z), 0i);
    let _e190 = (*world_2);
    param_16 = _e190;
    param_17 = _e165.x;
    param_18 = _e173.x;
    param_19 = _e181.x;
    param_20 = _e189.x;
    let _e196 = (*f)[0u];
    param_21 = _e196;
    let _e198 = (*f)[1u];
    param_22 = _e198;
    let _e199 = (*z_2);
    param_23 = _e199;
    let _e200 = (*bias_3);
    param_24 = _e200;
    let _e201 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e201;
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
        let _e173 = c_1;
        if (_e173 < 3i) {
            let _e175 = c_1;
            let _e178 = unnamed.cascadeMVP[_e175];
            let _e179 = (*worldPos);
            p = (_e178 * vec4<f32>(_e179.x, _e179.y, _e179.z, 1f)).xyz;
            let _e187 = p[0u];
            let _e190 = p[1u];
            let _e193 = (max(abs(_e187), abs(_e190)) >= 0.99f);
            phi_642_ = _e193;
            if !(_e193) {
                let _e196 = p[2u];
                phi_642_ = (_e196 <= 0f);
            }
            let _e199 = phi_642_;
            phi_649_ = _e199;
            if !(_e199) {
                let _e202 = p[2u];
                phi_649_ = (_e202 >= 1f);
            }
            let _e205 = phi_649_;
            if _e205 {
                continue;
            }
            let _e206 = c_1;
            (*outCascade) = _e206;
            let _e207 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e207).y;
            let _e210 = p;
            let _e214 = edge;
            texel = ((_e210.xy + vec2(1f)) * (0.5f * f32(_e214)));
            let _e218 = texel;
            let _e219 = vec2<i32>(_e218);
            let _e220 = c_1;
            let _e223 = vec3<i32>(_e219.x, _e219.y, _e220);
            let _e229 = textureLoad(shadowMap, vec2<i32>(_e223.x, _e223.y), i32(_e223.z), 0i);
            world_3 = _e229.x;
            let _e231 = texel;
            let _e234 = vec2<i32>((_e231 - vec2(0.5f)));
            let _e235 = c_1;
            let _e239 = edge;
            q_1 = (vec3<i32>(_e234.x, _e234.y, _e235) + vec3<i32>(_e239, 0i, 0i));
            let _e242 = texel;
            f_1 = fract((_e242 - vec2(0.5f)));
            let _e246 = c_1;
            let _e247 = c_1;
            bias_4 = ((1.5f + (f32((_e246 * _e247)) * 2f)) / 8192f);
            let _e253 = q_1;
            param_25 = _e253;
            let _e254 = f_1;
            param_26 = _e254;
            let _e255 = world_3;
            param_27 = _e255;
            let _e257 = p[2u];
            param_28 = _e257;
            let _e258 = bias_4;
            param_29 = _e258;
            let _e259 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e259;
            let _e262 = unnamed.cascadeSplits[3u];
            if (_e262 <= 0f) {
                let _e264 = opaque_1;
                return _e264;
            }
            let _e265 = q_1;
            let _e266 = edge;
            param_30 = (_e265 + vec3<i32>(_e266, 0i, 0i));
            let _e269 = f_1;
            param_31 = _e269;
            let _e270 = world_3;
            param_32 = _e270;
            let _e272 = p[2u];
            param_33 = _e272;
            let _e273 = bias_4;
            param_34 = _e273;
            let _e274 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e274;
            let _e275 = opaque_1;
            param_35 = _e275;
            let _e276 = shell_1;
            param_36 = _e276;
            let _e277 = world_3;
            param_37 = _e277;
            let _e279 = p[2u];
            param_38 = _e279;
            let _e280 = bias_4;
            param_39 = _e280;
            let _e281 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e281;
        } else {
            break;
        }
        continuing {
            let _e282 = c_1;
            c_1 = (_e282 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e151 = (*rgb);
    let _e152 = shadowData_1;
    param_40 = _e152.xyz;
    let _e155 = shadowData_1[3u];
    param_41 = _e155;
    let _e156 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e157 = param_42;
    ignoredCascade = _e157;
    return (_e151 * _e156);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e146 = (*staticLighting);
    return (_e146 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e151 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e151) {
        let _e153 = (*rgb_1);
        return _e153;
    }
    if override_type_3_ {
        let _e154 = (*rgb_1);
        param_44 = _e154;
        let _e155 = frag_tex_coord0_1;
        param_45 = _e155;
        let _e156 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e156;
    }
    if override_type_3_1 {
        let _e157 = (*rgb_1);
        param_46 = _e157;
        let _e158 = frag_tex_coord1_1;
        param_47 = _e158;
        let _e159 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e159;
    }
    let _e160 = (*rgb_1);
    return _e160;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e148 = (*rgb_2);
    let _e151 = unnamed.worldLightParams[0u];
    boosted = (_e148 * _e151);
    let _e154 = boosted[0u];
    let _e156 = boosted[1u];
    let _e158 = boosted[2u];
    peak = max(_e154, max(_e156, _e158));
    let _e161 = peak;
    if (_e161 > 1f) {
        let _e163 = peak;
        let _e164 = boosted;
        boosted = (_e164 / vec3(_e163));
    }
    let _e167 = boosted;
    return _e167;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e149 = (*c_2);
    (*c_2) = max(_e149, vec3<f32>(0f, 0f, 0f));
    let _e151 = (*c_2);
    cutoff = (_e151 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e153 = (*c_2);
    lo = (_e153 / vec3(12.92f));
    let _e156 = (*c_2);
    hi = pow(((_e156 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e161 = hi;
    let _e162 = lo;
    let _e163 = cutoff;
    return mix(_e161, _e162, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e163));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e151 = (*role);
    let _e153 = (*role);
    let _e158 = unnamed.packed_indices[(_e151 / 4u)][(_e153 % 4u)];
    let _e161 = (*role);
    let _e163 = (*role);
    let _e168 = unnamed.packed_indices[(_e161 / 4u)][(_e163 % 4u)];
    let _e173 = (*uv);
    let _e174 = textureSample(wired_bindless_images[(_e158 & 4095u)], wired_bindless_samplers[((_e168 >> bitcast<u32>(12i)) & 255u)], _e173);
    c_3 = _e174;
    let _e175 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e175))) == 0i) {
        let _e180 = c_3;
        param_48 = _e180.xyz;
        let _e182 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e182.x;
        c_3[1u] = _e182.y;
        c_3[2u] = _e182.z;
    }
    let _e189 = (*slot);
    if (lightmap_slot == (_e189 + 1i)) {
        let _e192 = c_3;
        param_49 = _e192.xyz;
        let _e194 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e194.x;
        c_3[1u] = _e194.y;
        c_3[2u] = _e194.z;
    }
    let _e201 = c_3;
    return _e201;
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

    let _e213 = (*lower);
    lo_1 = _e213.xyz;
    let _e215 = (*upper);
    hi_1 = _e215.xyz;
    let _e217 = (*ray);
    let _e220 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e217)) / max(abs(_e220), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e224 = lo_1;
    let _e225 = (*eye);
    let _e227 = inv;
    a_1 = ((_e224 - _e225) * _e227);
    let _e229 = hi_1;
    let _e230 = (*eye);
    let _e232 = inv;
    b_1 = ((_e229 - _e230) * _e232);
    let _e234 = a_1;
    let _e235 = b_1;
    nearT = min(_e234, _e235);
    let _e237 = a_1;
    let _e238 = b_1;
    farT = max(_e237, _e238);
    let _e241 = nearT[0u];
    let _e243 = nearT[1u];
    let _e245 = nearT[2u];
    enter = max(0f, max(_e241, max(_e243, _e245)));
    let _e250 = farT[0u];
    let _e252 = farT[1u];
    let _e254 = farT[2u];
    leave = min(1f, min(_e250, min(_e252, _e254)));
    let _e258 = leave;
    let _e259 = enter;
    if (_e258 <= _e259) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e262 = (*lower)[3u];
    let _e264 = scale;
    p_1 = floor((vec4(_e262) / _e264));
    let _e268 = (*upper)[3u];
    let _e270 = scale;
    q_2 = floor((vec4(_e268) / _e270));
    let _e273 = p_1;
    let _e274 = p_1;
    p_1 = ((_e273 - (floor((_e274 / vec4(64f))) * 64f)) / vec4(63f));
    let _e282 = q_2;
    let _e283 = q_2;
    q_2 = ((_e282 - (floor((_e283 / vec4(64f))) * 64f)) / vec4(63f));
    let _e291 = hi_1;
    let _e292 = lo_1;
    extent = ((_e291 - _e292) + vec3<f32>(0f, 0f, 128f));
    let _e295 = lo_1;
    let _e296 = p_1;
    let _e298 = extent;
    lightA = (_e295 + (_e296.xyz * _e298));
    let _e301 = lo_1;
    let _e302 = q_2;
    let _e304 = extent;
    lightB = (_e301 + (_e302.xyz * _e304));
    let _e308 = hi_1[2u];
    let _e310 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e308 - _e310) * 0.4f)));
    let _e315 = (*ray);
    distanceToSurface = max(length(_e315), 0.0001f);
    let _e318 = (*ray);
    let _e319 = distanceToSurface;
    direction = (_e318 / vec3(_e319));
    let _e322 = leave;
    let _e323 = enter;
    strideT = ((_e322 - _e323) * 0.25f);
    let _e326 = distanceToSurface;
    let _e327 = strideT;
    let _e329 = (*extinction);
    stepStops = ((_e326 * _e327) * _e329);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e331 = lo_1;
    let _e332 = (*lamp);
    let _e335 = (*lamp)[3u];
    gridLo = max(_e331, (_e332.xyz - vec3(_e335)));
    let _e339 = hi_1;
    let _e340 = (*lamp);
    let _e343 = (*lamp)[3u];
    gridHi = min(_e339, (_e340.xyz + vec3(_e343)));
    let _e347 = gridHi;
    let _e348 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e347 - _e348), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e352 = i;
        if (_e352 < 4i) {
            let _e354 = (*eye);
            let _e355 = (*ray);
            let _e356 = enter;
            let _e357 = i;
            let _e360 = strideT;
            pos = (_e354 + (_e355 * (_e356 + ((f32(_e357) + 0.5f) * _e360))));
            let _e366 = hi_1[2u];
            let _e368 = pos[2u];
            height = max((_e366 - _e368), 0f);
            let _e371 = pos;
            fold = sin(dot(_e371, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e374 = fold;
            let _e375 = pos;
            let _e377 = fold;
            strata = (_e374 * sin((dot(_e375, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e377)));
            let _e381 = height;
            let _e382 = strata;
            layer = max(0f, (_e381 * (1f + (0.32f * _e382))));
            let _e387 = edge_1;
            let _e388 = layer;
            let _e390 = height;
            let _e396 = strata;
            density = ((smoothstep(0f, _e387, _e388) * (0.78f + (0.42f * min((_e390 / 64f), 1f)))) * (1f + (0.22f * _e396)));
            let _e400 = transmission;
            let _e401 = stepStops;
            let _e403 = density;
            nextT = (_e400 * exp2((-(_e401) * _e403)));
            let _e407 = lightA;
            let _e408 = pos;
            da = (_e407 - _e408);
            let _e410 = lightB;
            let _e411 = pos;
            db = (_e410 - _e411);
            let _e413 = da;
            let _e414 = da;
            fallA = (16384f / (16384f + dot(_e413, _e414)));
            let _e418 = db;
            let _e419 = db;
            fallB = (16384f / (16384f + dot(_e418, _e419)));
            let _e424 = p_1[3u];
            let _e425 = fallA;
            let _e427 = direction;
            let _e428 = da;
            let _e431 = fallA;
            let _e438 = q_2[3u];
            let _e439 = fallB;
            let _e441 = direction;
            let _e442 = db;
            let _e445 = fallB;
            direct = (((_e424 * _e425) * (1f + (((0.65f * dot(_e427, _e428)) * sqrt(_e431)) / 128f))) + ((_e438 * _e439) * (1f + (((0.65f * dot(_e441, _e442)) * sqrt(_e445)) / 128f))));
            let _e453 = p_1[3u];
            let _e455 = q_2[3u];
            let _e459 = direct;
            source = ((1f - (0.12f * max(_e453, _e455))) + (1.1f * _e459));
            let _e462 = transmission;
            let _e463 = nextT;
            let _e465 = source;
            let _e467 = scatter;
            scatter = (_e467 + ((_e462 - _e463) * _e465));
            let _e469 = (*lamp);
            let _e471 = pos;
            toLamp = (_e469.xyz - _e471);
            let _e473 = toLamp;
            let _e474 = toLamp;
            d2_ = dot(_e473, _e474);
            let _e477 = (*lamp)[3u];
            let _e478 = (_e477 > 0f);
            phi_1169_ = _e478;
            if _e478 {
                let _e479 = d2_;
                let _e481 = (*lamp)[3u];
                let _e483 = (*lamp)[3u];
                phi_1169_ = (_e479 < (_e481 * _e483));
            }
            let _e487 = phi_1169_;
            if _e487 {
                let _e488 = pos;
                let _e489 = gridLo;
                let _e491 = gridScale;
                uv_1 = clamp((((_e488 - _e489) * _e491) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e495 = uv_1;
                cell = min(floor(_e495), vec3<f32>(6f, 6f, 1f));
                let _e498 = uv_1;
                let _e499 = cell;
                w = (_e498 - _e499);
                let _e502 = cell[0u];
                x_1 = i32(_e502);
                let _e504 = x_1;
                if (_e504 < 4i) {
                    let _e506 = x_1;
                    let _e509 = (*maskA)[(_e506 & 3i)];
                    local = _e509;
                } else {
                    let _e510 = x_1;
                    let _e513 = (*maskB)[(_e510 & 3i)];
                    local = _e513;
                }
                let _e514 = local;
                a0_ = _e514;
                let _e515 = x_1;
                if (_e515 < 3i) {
                    let _e517 = x_1;
                    let _e521 = (*maskA)[((_e517 + 1i) & 3i)];
                    local_1 = _e521;
                } else {
                    let _e522 = x_1;
                    let _e526 = (*maskB)[((_e522 + 1i) & 3i)];
                    local_1 = _e526;
                }
                let _e527 = local_1;
                a1_ = _e527;
                let _e528 = a0_;
                let _e529 = a1_;
                let _e530 = a0_;
                let _e531 = a1_;
                let _e534 = cell[1u];
                let _e537 = cell[2u];
                packedBits = ((vec4<f32>(_e528, _e529, _e530, _e531) * exp2((-(_e534) - (8f * _e537)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e543 = packedBits;
                bits = floor(_e543);
                let _e545 = bits;
                shifted = floor((_e545 * 0.5f));
                let _e548 = bits;
                let _e549 = shifted;
                let _e552 = shifted;
                let _e553 = shifted;
                let _e559 = w[1u];
                vis = mix((_e548 - (_e549 * 2f)), (_e552 - (floor((_e553 * 0.5f)) * 2f)), vec4(_e559));
                let _e562 = vis;
                let _e564 = vis;
                let _e567 = w[0u];
                slices = mix(_e562.xz, _e564.yw, vec2(_e567));
                let _e571 = slices[0u];
                let _e573 = slices[1u];
                let _e575 = w[2u];
                visibility = mix(_e571, _e573, _e575);
                let _e577 = d2_;
                let _e579 = (*lamp)[3u];
                let _e581 = (*lamp)[3u];
                radial = (1f - (_e577 / (_e579 * _e581)));
                let _e585 = direction;
                let _e586 = toLamp;
                let _e588 = d2_;
                mu = (dot(_e585, _e586) / sqrt((_e588 + 64f)));
                let _e592 = mu;
                denom = (1.2025f - (0.9f * _e592));
                let _e595 = denom;
                let _e596 = denom;
                phase = (0.7975f / (_e595 * sqrt(_e596)));
                let _e600 = transmission;
                let _e601 = nextT;
                let _e603 = visibility;
                let _e605 = radial;
                let _e607 = radial;
                let _e609 = phase;
                let _e611 = shaft;
                shaft = (_e611 + (((((_e600 - _e601) * _e603) * _e605) * _e607) * _e609));
            }
            let _e613 = nextT;
            transmission = _e613;
            continue;
        } else {
            break;
        }
        continuing {
            let _e614 = i;
            i = (_e614 + 1i);
        }
    }
    let _e616 = transmission;
    let _e617 = scatter;
    let _e618 = shaft;
    return vec3<f32>(_e616, _e617, _e618);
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
    var sampledColor0_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var sampledColor1_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_64: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1541_: bool;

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
    param_58 = 0u;
    let _e250 = frag_tex_coord0_1;
    param_59 = _e250;
    param_60 = 0i;
    let _e251 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor0_ = _e251;
    param_61 = 1u;
    let _e252 = frag_tex_coord1_1;
    param_62 = _e252;
    param_63 = 1i;
    let _e253 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor1_ = _e253;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e258 = sampledColor0_;
    let _e259 = frag_color;
    color0_ = (_e258 * _e259);
    if override_type_3_2 {
        let _e261 = sampledColor1_;
        color1_ = _e261;
        let _e262 = color0_;
        let _e264 = color1_;
        let _e266 = (_e262.xyz + _e264.xyz);
        let _e268 = color0_[3u];
        let _e270 = color1_[3u];
        base = vec4<f32>(_e266.x, _e266.y, _e266.z, (_e268 * _e270));
    } else {
        if override_type_3_3 {
            let _e276 = sampledColor1_;
            let _e277 = frag_color;
            color1_1 = (_e276 * _e277);
            let _e279 = color0_;
            let _e281 = color1_1;
            let _e283 = (_e279.xyz + _e281.xyz);
            let _e285 = color0_[3u];
            let _e287 = color1_1[3u];
            base = vec4<f32>(_e283.x, _e283.y, _e283.z, (_e285 * _e287));
        } else {
            let _e293 = sampledColor1_;
            let _e294 = frag_color;
            color1_2 = (_e293 * _e294);
            let _e296 = color0_;
            let _e298 = color1_2;
            let _e300 = (_e296.xyz * _e298.xyz);
            base[0u] = _e300.x;
            base[1u] = _e300.y;
            base[2u] = _e300.z;
            let _e308 = color0_[3u];
            let _e310 = color1_2[3u];
            base[3u] = (_e308 * _e310);
        }
    }
    let _e313 = base;
    param_64 = _e313.xyz;
    let _e315 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_64));
    base[0u] = _e315.x;
    base[1u] = _e315.y;
    base[2u] = _e315.z;
    phi_1541_ = override_type_3_4;
    if override_type_3_4 {
        let _e323 = unnamed.worldLightParams;
        phi_1541_ = any((_e323.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e328 = phi_1541_;
    if _e328 {
        let _e331 = unnamed.worldLightParams[1u];
        wetness = clamp(_e331, 0f, 1f);
        let _e335 = unnamed.worldLightParams[2u];
        frost = clamp(_e335, 0f, 1f);
        let _e337 = base;
        luminance = dot(_e337.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e340 = wetness;
        let _e342 = base;
        let _e344 = (_e342.xyz * mix(1f, 0.82f, _e340));
        base[0u] = _e344.x;
        base[1u] = _e344.y;
        base[2u] = _e344.z;
        let _e351 = base;
        let _e353 = luminance;
        let _e355 = luminance;
        let _e357 = luminance;
        let _e359 = frost;
        let _e362 = mix(_e351.xyz, vec3<f32>((_e353 * 0.88f), (_e355 * 0.94f), _e357), vec3((_e359 * 0.55f)));
        base[0u] = _e362.x;
        base[1u] = _e362.y;
        base[2u] = _e362.z;
    }
    let _e371 = unnamed.materialFactors[0u];
    if (_e371 >= 0f) {
        let _e374 = unnamed.materialBaseColor;
        let _e375 = base;
        base = (_e375 * _e374);
    }
    let _e377 = color0_;
    let _e380 = unnamed.emissionRadiance;
    let _e383 = base;
    let _e385 = (_e383.xyz + (_e377.xyz * _e380.xyz));
    base[0u] = _e385.x;
    base[1u] = _e385.y;
    base[2u] = _e385.z;
    let _e392 = wired_advanced_fog_enabled_u0028_();
    if _e392 {
        let _e393 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e393;
        if override_type_3_5 {
            let _e394 = fogAmount;
            let _e396 = base;
            let _e398 = (_e396.xyz * (1f - _e394));
            base[0u] = _e398.x;
            base[1u] = _e398.y;
            base[2u] = _e398.z;
        } else {
            if override_type_3_6 {
                let _e405 = fogAmount;
                let _e407 = base;
                base = (_e407 * (1f - _e405));
            } else {
                if override_type_3_7 {
                    let _e409 = fogAmount;
                    let _e412 = base[3u];
                    base[3u] = (_e412 * (1f - _e409));
                } else {
                    let _e415 = base;
                    let _e418 = unnamed.advancedFogColorDensity;
                    let _e420 = fogAmount;
                    let _e422 = mix(_e415.xyz, _e418.xyz, vec3(_e420));
                    base[0u] = _e422.x;
                    base[1u] = _e422.y;
                    base[2u] = _e422.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e429 = base;
            let _e432 = fog[3u];
            let _e434 = (_e429.xyz * (1f - _e432));
            base[0u] = _e434.x;
            base[1u] = _e434.y;
            base[2u] = _e434.z;
        } else {
            if override_type_3_9 {
                let _e441 = base;
                let _e443 = fog[3u];
                base = (_e441 * (1f - _e443));
            } else {
                if override_type_3_10 {
                    let _e447 = base[3u];
                    let _e449 = fog[3u];
                    base[3u] = (_e447 * (1f - _e449));
                } else {
                    let _e453 = base;
                    let _e454 = fog;
                    let _e456 = fog[3u];
                    base = mix(_e453, _e454, vec4(_e456));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e460 = base[3u];
        if (_e460 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e462 = base;
            let _e464 = base;
            if (dot(_e462.xyz, _e464.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e468 = base;
    out_color = _e468;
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
