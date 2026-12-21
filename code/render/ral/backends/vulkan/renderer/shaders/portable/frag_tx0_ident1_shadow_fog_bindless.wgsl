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
@id(10) override acff: i32 = 0i;
override override_type_3_2: bool = (acff == 1i);
override override_type_3_3: bool = (acff == 2i);
override override_type_3_4: bool = (acff == 3i);
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e141 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e141 + 0.5f));
    let _e146 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e148 = fogType;
    let _e151 = fogType;
    return (((_e146 > 0.5f) && (_e148 >= 1i)) && (_e151 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e141 = wired_advanced_fog_enabled_u0028_();
    if !(_e141) {
        return 0f;
    }
    let _e144 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e144, 0.000001f));
    let _e149 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e149 + 0.5f));
    let _e152 = fogType_1;
    if (_e152 == 1i) {
        let _e156 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e156 <= 0f) {
            return 0f;
        }
        let _e158 = viewDepth;
        let _e161 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e158 / _e161), 0f, 1f);
    }
    let _e166 = unnamed.advancedFogColorDensity[3u];
    let _e168 = viewDepth;
    opticalDepth = (max(_e166, 0f) * _e168);
    let _e170 = fogType_1;
    if (_e170 == 2i) {
        let _e172 = opticalDepth;
        return clamp((1f - exp(-(_e172))), 0f, 1f);
    }
    let _e177 = opticalDepth;
    let _e178 = opticalDepth;
    return clamp((1f - exp(-((_e177 * _e178)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e145 = (*worldDepth);
    let _e146 = (*receiver);
    let _e147 = (*bias);
    world = select(1f, 0.88f, (_e145 < (_e146 - _e147)));
    let _e151 = world;
    let _e152 = (*shell);
    let _e153 = world;
    filtered = (_e151 + ((_e152 - _e153) * 0.35f));
    let _e157 = (*opaque);
    let _e158 = filtered;
    let _e160 = (*opaque);
    let _e161 = filtered;
    return select(_e161, _e160, (_e157 < _e158));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_368_: bool;

    let _e145 = (*receiver_1);
    let _e146 = (*bias_1);
    z = (_e145 - _e146);
    let _e148 = (*worldDepth_1);
    let _e149 = z;
    world_1 = select(1f, 0.88f, (_e148 < _e149));
    let _e152 = (*modelDepth);
    let _e153 = z;
    let _e154 = (_e152 >= _e153);
    phi_368_ = _e154;
    if !(_e154) {
        let _e156 = (*worldDepth_1);
        let _e157 = (*modelDepth);
        let _e159 = (*worldDepth_1);
        let _e160 = z;
        phi_368_ = ((_e156 > _e157) && (_e159 < _e160));
    }
    let _e164 = phi_368_;
    if _e164 {
        let _e165 = world_1;
        return _e165;
    }
    let _e166 = (*receiver_1);
    let _e167 = (*modelDepth);
    gap = ((_e166 - _e167) * 8192f);
    let _e170 = world_1;
    let _e171 = gap;
    return (_e170 * (0.48f + (0.52f * smoothstep(80f, 112f, _e171))));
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

    let _e174 = (*receiver_2);
    let _e175 = (*bias_2);
    z_1 = (_e174 - _e175);
    let _e177 = (*d00_);
    let _e178 = z_1;
    let _e180 = (*d10_);
    let _e181 = z_1;
    let _e184 = (*d01_);
    let _e185 = z_1;
    let _e188 = (*d11_);
    let _e189 = z_1;
    if ((((_e177 >= _e178) && (_e180 >= _e181)) && (_e184 >= _e185)) && (_e188 >= _e189)) {
        let _e192 = (*worldDepth_2);
        let _e193 = z_1;
        return select(1f, 0.88f, (_e192 < _e193));
    }
    let _e196 = (*worldDepth_2);
    param = _e196;
    let _e197 = (*d00_);
    param_1 = _e197;
    let _e198 = (*receiver_2);
    param_2 = _e198;
    let _e199 = (*bias_2);
    param_3 = _e199;
    let _e200 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e200;
    let _e201 = (*worldDepth_2);
    param_4 = _e201;
    let _e202 = (*d10_);
    param_5 = _e202;
    let _e203 = (*receiver_2);
    param_6 = _e203;
    let _e204 = (*bias_2);
    param_7 = _e204;
    let _e205 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e205;
    let _e206 = (*worldDepth_2);
    param_8 = _e206;
    let _e207 = (*d01_);
    param_9 = _e207;
    let _e208 = (*receiver_2);
    param_10 = _e208;
    let _e209 = (*bias_2);
    param_11 = _e209;
    let _e210 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e210;
    let _e211 = (*worldDepth_2);
    param_12 = _e211;
    let _e212 = (*d11_);
    param_13 = _e212;
    let _e213 = (*receiver_2);
    param_14 = _e213;
    let _e214 = (*bias_2);
    param_15 = _e214;
    let _e215 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e215;
    let _e216 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e216);
    let _e218 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e218);
    let _e220 = a;
    let _e221 = b;
    let _e222 = a;
    let _e224 = (*x);
    row0_ = (_e220 + ((_e221 - _e222) * _e224));
    let _e227 = c;
    let _e228 = d;
    let _e229 = c;
    let _e231 = (*x);
    row1_ = (_e227 + ((_e228 - _e229) * _e231));
    let _e234 = row0_;
    let _e235 = row1_;
    let _e236 = row0_;
    let _e238 = (*y);
    mean = (_e234 + ((_e235 - _e236) * _e238));
    let _e241 = a;
    let _e242 = a;
    let _e244 = b;
    let _e245 = b;
    let _e247 = a;
    let _e248 = a;
    let _e251 = (*x);
    sq0_ = ((_e241 * _e242) + (((_e244 * _e245) - (_e247 * _e248)) * _e251));
    let _e254 = c;
    let _e255 = c;
    let _e257 = d;
    let _e258 = d;
    let _e260 = c;
    let _e261 = c;
    let _e264 = (*x);
    sq1_ = ((_e254 * _e255) + (((_e257 * _e258) - (_e260 * _e261)) * _e264));
    let _e267 = sq0_;
    let _e268 = sq1_;
    let _e269 = sq0_;
    let _e271 = (*y);
    let _e274 = mean;
    let _e275 = mean;
    variance = ((_e267 + ((_e268 - _e269) * _e271)) - (_e274 * _e275));
    let _e278 = mean;
    let _e279 = variance;
    return (_e278 - (1.75f * _e279));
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

    let _e152 = (*q);
    let _e158 = textureLoad(shadowMap, vec2<i32>(_e152.x, _e152.y), i32(_e152.z), 0i);
    let _e159 = (*q);
    let _e160 = (_e159 + vec3<i32>(1i, 0i, 0i));
    let _e166 = textureLoad(shadowMap, vec2<i32>(_e160.x, _e160.y), i32(_e160.z), 0i);
    let _e167 = (*q);
    let _e168 = (_e167 + vec3<i32>(0i, 1i, 0i));
    let _e174 = textureLoad(shadowMap, vec2<i32>(_e168.x, _e168.y), i32(_e168.z), 0i);
    let _e175 = (*q);
    let _e176 = (_e175 + vec3<i32>(1i, 1i, 0i));
    let _e182 = textureLoad(shadowMap, vec2<i32>(_e176.x, _e176.y), i32(_e176.z), 0i);
    let _e183 = (*world_2);
    param_16 = _e183;
    param_17 = _e158.x;
    param_18 = _e166.x;
    param_19 = _e174.x;
    param_20 = _e182.x;
    let _e189 = (*f)[0u];
    param_21 = _e189;
    let _e191 = (*f)[1u];
    param_22 = _e191;
    let _e192 = (*z_2);
    param_23 = _e192;
    let _e193 = (*bias_3);
    param_24 = _e193;
    let _e194 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e194;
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
        let _e166 = c_1;
        if (_e166 < 3i) {
            let _e168 = c_1;
            let _e171 = unnamed.cascadeMVP[_e168];
            let _e172 = (*worldPos);
            p = (_e171 * vec4<f32>(_e172.x, _e172.y, _e172.z, 1f)).xyz;
            let _e180 = p[0u];
            let _e183 = p[1u];
            let _e186 = (max(abs(_e180), abs(_e183)) >= 0.99f);
            phi_642_ = _e186;
            if !(_e186) {
                let _e189 = p[2u];
                phi_642_ = (_e189 <= 0f);
            }
            let _e192 = phi_642_;
            phi_649_ = _e192;
            if !(_e192) {
                let _e195 = p[2u];
                phi_649_ = (_e195 >= 1f);
            }
            let _e198 = phi_649_;
            if _e198 {
                continue;
            }
            let _e199 = c_1;
            (*outCascade) = _e199;
            let _e200 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e200).y;
            let _e203 = p;
            let _e207 = edge;
            texel = ((_e203.xy + vec2(1f)) * (0.5f * f32(_e207)));
            let _e211 = texel;
            let _e212 = vec2<i32>(_e211);
            let _e213 = c_1;
            let _e216 = vec3<i32>(_e212.x, _e212.y, _e213);
            let _e222 = textureLoad(shadowMap, vec2<i32>(_e216.x, _e216.y), i32(_e216.z), 0i);
            world_3 = _e222.x;
            let _e224 = texel;
            let _e227 = vec2<i32>((_e224 - vec2(0.5f)));
            let _e228 = c_1;
            let _e232 = edge;
            q_1 = (vec3<i32>(_e227.x, _e227.y, _e228) + vec3<i32>(_e232, 0i, 0i));
            let _e235 = texel;
            f_1 = fract((_e235 - vec2(0.5f)));
            let _e239 = c_1;
            let _e240 = c_1;
            bias_4 = ((1.5f + (f32((_e239 * _e240)) * 2f)) / 8192f);
            let _e246 = q_1;
            param_25 = _e246;
            let _e247 = f_1;
            param_26 = _e247;
            let _e248 = world_3;
            param_27 = _e248;
            let _e250 = p[2u];
            param_28 = _e250;
            let _e251 = bias_4;
            param_29 = _e251;
            let _e252 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e252;
            let _e255 = unnamed.cascadeSplits[3u];
            if (_e255 <= 0f) {
                let _e257 = opaque_1;
                return _e257;
            }
            let _e258 = q_1;
            let _e259 = edge;
            param_30 = (_e258 + vec3<i32>(_e259, 0i, 0i));
            let _e262 = f_1;
            param_31 = _e262;
            let _e263 = world_3;
            param_32 = _e263;
            let _e265 = p[2u];
            param_33 = _e265;
            let _e266 = bias_4;
            param_34 = _e266;
            let _e267 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e267;
            let _e268 = opaque_1;
            param_35 = _e268;
            let _e269 = shell_1;
            param_36 = _e269;
            let _e270 = world_3;
            param_37 = _e270;
            let _e272 = p[2u];
            param_38 = _e272;
            let _e273 = bias_4;
            param_39 = _e273;
            let _e274 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e274;
        } else {
            break;
        }
        continuing {
            let _e275 = c_1;
            c_1 = (_e275 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e144 = (*rgb);
    let _e145 = shadowData_1;
    param_40 = _e145.xyz;
    let _e148 = shadowData_1[3u];
    param_41 = _e148;
    let _e149 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e150 = param_42;
    ignoredCascade = _e150;
    return (_e144 * _e149);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e139 = (*staticLighting);
    return (_e139 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;

    param_43 = lightmap_slot;
    let _e142 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e142) {
        let _e144 = (*rgb_1);
        return _e144;
    }
    if override_type_3_ {
        let _e145 = (*rgb_1);
        param_44 = _e145;
        let _e146 = frag_tex_coord0_1;
        param_45 = _e146;
        let _e147 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e147;
    }
    let _e148 = (*rgb_1);
    return _e148;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e141 = (*rgb_2);
    let _e144 = unnamed.worldLightParams[0u];
    boosted = (_e141 * _e144);
    let _e147 = boosted[0u];
    let _e149 = boosted[1u];
    let _e151 = boosted[2u];
    peak = max(_e147, max(_e149, _e151));
    let _e154 = peak;
    if (_e154 > 1f) {
        let _e156 = peak;
        let _e157 = boosted;
        boosted = (_e157 / vec3(_e156));
    }
    let _e160 = boosted;
    return _e160;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e142 = (*c_2);
    (*c_2) = max(_e142, vec3<f32>(0f, 0f, 0f));
    let _e144 = (*c_2);
    cutoff = (_e144 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e146 = (*c_2);
    lo = (_e146 / vec3(12.92f));
    let _e149 = (*c_2);
    hi = pow(((_e149 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e154 = hi;
    let _e155 = lo;
    let _e156 = cutoff;
    return mix(_e154, _e155, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e156));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;

    let _e144 = (*role);
    let _e146 = (*role);
    let _e151 = unnamed.packed_indices[(_e144 / 4u)][(_e146 % 4u)];
    let _e154 = (*role);
    let _e156 = (*role);
    let _e161 = unnamed.packed_indices[(_e154 / 4u)][(_e156 % 4u)];
    let _e166 = (*uv);
    let _e167 = textureSample(wired_bindless_images[(_e151 & 4095u)], wired_bindless_samplers[((_e161 >> bitcast<u32>(12i)) & 255u)], _e166);
    c_3 = _e167;
    let _e168 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e168))) == 0i) {
        let _e173 = c_3;
        param_46 = _e173.xyz;
        let _e175 = sRGBToLinear_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e175.x;
        c_3[1u] = _e175.y;
        c_3[2u] = _e175.z;
    }
    let _e182 = (*slot);
    if (lightmap_slot == (_e182 + 1i)) {
        let _e185 = c_3;
        param_47 = _e185.xyz;
        let _e187 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e187.x;
        c_3[1u] = _e187.y;
        c_3[2u] = _e187.z;
    }
    let _e194 = c_3;
    return _e194;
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
    var phi_1159_: bool;

    let _e206 = (*lower);
    lo_1 = _e206.xyz;
    let _e208 = (*upper);
    hi_1 = _e208.xyz;
    let _e210 = (*ray);
    let _e213 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e210)) / max(abs(_e213), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e217 = lo_1;
    let _e218 = (*eye);
    let _e220 = inv;
    a_1 = ((_e217 - _e218) * _e220);
    let _e222 = hi_1;
    let _e223 = (*eye);
    let _e225 = inv;
    b_1 = ((_e222 - _e223) * _e225);
    let _e227 = a_1;
    let _e228 = b_1;
    nearT = min(_e227, _e228);
    let _e230 = a_1;
    let _e231 = b_1;
    farT = max(_e230, _e231);
    let _e234 = nearT[0u];
    let _e236 = nearT[1u];
    let _e238 = nearT[2u];
    enter = max(0f, max(_e234, max(_e236, _e238)));
    let _e243 = farT[0u];
    let _e245 = farT[1u];
    let _e247 = farT[2u];
    leave = min(1f, min(_e243, min(_e245, _e247)));
    let _e251 = leave;
    let _e252 = enter;
    if (_e251 <= _e252) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e255 = (*lower)[3u];
    let _e257 = scale;
    p_1 = floor((vec4(_e255) / _e257));
    let _e261 = (*upper)[3u];
    let _e263 = scale;
    q_2 = floor((vec4(_e261) / _e263));
    let _e266 = p_1;
    let _e267 = p_1;
    p_1 = ((_e266 - (floor((_e267 / vec4(64f))) * 64f)) / vec4(63f));
    let _e275 = q_2;
    let _e276 = q_2;
    q_2 = ((_e275 - (floor((_e276 / vec4(64f))) * 64f)) / vec4(63f));
    let _e284 = hi_1;
    let _e285 = lo_1;
    extent = ((_e284 - _e285) + vec3<f32>(0f, 0f, 128f));
    let _e288 = lo_1;
    let _e289 = p_1;
    let _e291 = extent;
    lightA = (_e288 + (_e289.xyz * _e291));
    let _e294 = lo_1;
    let _e295 = q_2;
    let _e297 = extent;
    lightB = (_e294 + (_e295.xyz * _e297));
    let _e301 = hi_1[2u];
    let _e303 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e301 - _e303) * 0.4f)));
    let _e308 = (*ray);
    distanceToSurface = max(length(_e308), 0.0001f);
    let _e311 = (*ray);
    let _e312 = distanceToSurface;
    direction = (_e311 / vec3(_e312));
    let _e315 = leave;
    let _e316 = enter;
    strideT = ((_e315 - _e316) * 0.25f);
    let _e319 = distanceToSurface;
    let _e320 = strideT;
    let _e322 = (*extinction);
    stepStops = ((_e319 * _e320) * _e322);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e324 = lo_1;
    let _e325 = (*lamp);
    let _e328 = (*lamp)[3u];
    gridLo = max(_e324, (_e325.xyz - vec3(_e328)));
    let _e332 = hi_1;
    let _e333 = (*lamp);
    let _e336 = (*lamp)[3u];
    gridHi = min(_e332, (_e333.xyz + vec3(_e336)));
    let _e340 = gridHi;
    let _e341 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e340 - _e341), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e345 = i;
        if (_e345 < 4i) {
            let _e347 = (*eye);
            let _e348 = (*ray);
            let _e349 = enter;
            let _e350 = i;
            let _e353 = strideT;
            pos = (_e347 + (_e348 * (_e349 + ((f32(_e350) + 0.5f) * _e353))));
            let _e359 = hi_1[2u];
            let _e361 = pos[2u];
            height = max((_e359 - _e361), 0f);
            let _e364 = pos;
            fold = sin(dot(_e364, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e367 = fold;
            let _e368 = pos;
            let _e370 = fold;
            strata = (_e367 * sin((dot(_e368, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e370)));
            let _e374 = height;
            let _e375 = strata;
            layer = max(0f, (_e374 * (1f + (0.32f * _e375))));
            let _e380 = edge_1;
            let _e381 = layer;
            let _e383 = height;
            let _e389 = strata;
            density = ((smoothstep(0f, _e380, _e381) * (0.78f + (0.42f * min((_e383 / 64f), 1f)))) * (1f + (0.22f * _e389)));
            let _e393 = transmission;
            let _e394 = stepStops;
            let _e396 = density;
            nextT = (_e393 * exp2((-(_e394) * _e396)));
            let _e400 = lightA;
            let _e401 = pos;
            da = (_e400 - _e401);
            let _e403 = lightB;
            let _e404 = pos;
            db = (_e403 - _e404);
            let _e406 = da;
            let _e407 = da;
            fallA = (16384f / (16384f + dot(_e406, _e407)));
            let _e411 = db;
            let _e412 = db;
            fallB = (16384f / (16384f + dot(_e411, _e412)));
            let _e417 = p_1[3u];
            let _e418 = fallA;
            let _e420 = direction;
            let _e421 = da;
            let _e424 = fallA;
            let _e431 = q_2[3u];
            let _e432 = fallB;
            let _e434 = direction;
            let _e435 = db;
            let _e438 = fallB;
            direct = (((_e417 * _e418) * (1f + (((0.65f * dot(_e420, _e421)) * sqrt(_e424)) / 128f))) + ((_e431 * _e432) * (1f + (((0.65f * dot(_e434, _e435)) * sqrt(_e438)) / 128f))));
            let _e446 = p_1[3u];
            let _e448 = q_2[3u];
            let _e452 = direct;
            source = ((1f - (0.12f * max(_e446, _e448))) + (1.1f * _e452));
            let _e455 = transmission;
            let _e456 = nextT;
            let _e458 = source;
            let _e460 = scatter;
            scatter = (_e460 + ((_e455 - _e456) * _e458));
            let _e462 = (*lamp);
            let _e464 = pos;
            toLamp = (_e462.xyz - _e464);
            let _e466 = toLamp;
            let _e467 = toLamp;
            d2_ = dot(_e466, _e467);
            let _e470 = (*lamp)[3u];
            let _e471 = (_e470 > 0f);
            phi_1159_ = _e471;
            if _e471 {
                let _e472 = d2_;
                let _e474 = (*lamp)[3u];
                let _e476 = (*lamp)[3u];
                phi_1159_ = (_e472 < (_e474 * _e476));
            }
            let _e480 = phi_1159_;
            if _e480 {
                let _e481 = pos;
                let _e482 = gridLo;
                let _e484 = gridScale;
                uv_1 = clamp((((_e481 - _e482) * _e484) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e488 = uv_1;
                cell = min(floor(_e488), vec3<f32>(6f, 6f, 1f));
                let _e491 = uv_1;
                let _e492 = cell;
                w = (_e491 - _e492);
                let _e495 = cell[0u];
                x_1 = i32(_e495);
                let _e497 = x_1;
                if (_e497 < 4i) {
                    let _e499 = x_1;
                    let _e502 = (*maskA)[(_e499 & 3i)];
                    local = _e502;
                } else {
                    let _e503 = x_1;
                    let _e506 = (*maskB)[(_e503 & 3i)];
                    local = _e506;
                }
                let _e507 = local;
                a0_ = _e507;
                let _e508 = x_1;
                if (_e508 < 3i) {
                    let _e510 = x_1;
                    let _e514 = (*maskA)[((_e510 + 1i) & 3i)];
                    local_1 = _e514;
                } else {
                    let _e515 = x_1;
                    let _e519 = (*maskB)[((_e515 + 1i) & 3i)];
                    local_1 = _e519;
                }
                let _e520 = local_1;
                a1_ = _e520;
                let _e521 = a0_;
                let _e522 = a1_;
                let _e523 = a0_;
                let _e524 = a1_;
                let _e527 = cell[1u];
                let _e530 = cell[2u];
                packedBits = ((vec4<f32>(_e521, _e522, _e523, _e524) * exp2((-(_e527) - (8f * _e530)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e536 = packedBits;
                bits = floor(_e536);
                let _e538 = bits;
                shifted = floor((_e538 * 0.5f));
                let _e541 = bits;
                let _e542 = shifted;
                let _e545 = shifted;
                let _e546 = shifted;
                let _e552 = w[1u];
                vis = mix((_e541 - (_e542 * 2f)), (_e545 - (floor((_e546 * 0.5f)) * 2f)), vec4(_e552));
                let _e555 = vis;
                let _e557 = vis;
                let _e560 = w[0u];
                slices = mix(_e555.xz, _e557.yw, vec2(_e560));
                let _e564 = slices[0u];
                let _e566 = slices[1u];
                let _e568 = w[2u];
                visibility = mix(_e564, _e566, _e568);
                let _e570 = d2_;
                let _e572 = (*lamp)[3u];
                let _e574 = (*lamp)[3u];
                radial = (1f - (_e570 / (_e572 * _e574)));
                let _e578 = direction;
                let _e579 = toLamp;
                let _e581 = d2_;
                mu = (dot(_e578, _e579) / sqrt((_e581 + 64f)));
                let _e585 = mu;
                denom = (1.2025f - (0.9f * _e585));
                let _e588 = denom;
                let _e589 = denom;
                phase = (0.7975f / (_e588 * sqrt(_e589)));
                let _e593 = transmission;
                let _e594 = nextT;
                let _e596 = visibility;
                let _e598 = radial;
                let _e600 = radial;
                let _e602 = phase;
                let _e604 = shaft;
                shaft = (_e604 + (((((_e593 - _e594) * _e596) * _e598) * _e600) * _e602));
            }
            let _e606 = nextT;
            transmission = _e606;
            continue;
        } else {
            break;
        }
        continuing {
            let _e607 = i;
            i = (_e607 + 1i);
        }
    }
    let _e609 = transmission;
    let _e610 = scatter;
    let _e611 = shaft;
    return vec3<f32>(_e609, _e610, _e611);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;
    var param_50: vec4<f32>;
    var param_51: vec4<f32>;
    var param_52: f32;
    var param_53: vec4<f32>;
    var param_54: vec4<f32>;
    var param_55: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_56: u32;
    var param_57: vec2<f32>;
    var param_58: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_59: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1454_: bool;

    let _e162 = unnamed.fogEyeT[3u];
    if (_e162 > 0f) {
        let _e164 = fog_tex_coord_1;
        let _e166 = unnamed.fogEyeT;
        let _e170 = unnamed.fogEyeT;
        param_48 = _e170.xyz;
        param_49 = (_e164 - _e166.xyz);
        let _e173 = unnamed.fogDistanceVector;
        param_50 = _e173;
        let _e175 = unnamed.fogDepthVector;
        param_51 = _e175;
        let _e178 = unnamed.fogEyeT[3u];
        param_52 = _e178;
        let _e180 = unnamed.fogLamp;
        param_53 = _e180;
        let _e182 = unnamed.fogMaskA;
        param_54 = _e182;
        let _e184 = unnamed.fogMaskB;
        param_55 = _e184;
        let _e185 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_48), (&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55));
        transfer = _e185;
        let _e187 = transfer[0u];
        opacity = (1f - _e187);
        let _e190 = unnamed.fogColor;
        let _e193 = transfer[1u];
        let _e196 = unnamed.fogRgb;
        let _e199 = transfer[2u];
        let _e202 = opacity;
        let _e205 = (((_e190.xyz * _e193) + (_e196.xyz * _e199)) / vec3(max(_e202, 0.000001f)));
        let _e206 = opacity;
        let _e209 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e205.x, _e205.y, _e205.z, (_e206 * _e209));
    } else {
        let _e218 = unnamed.packed_indices[0i][3u];
        let _e224 = unnamed.packed_indices[0i][3u];
        let _e229 = fog_tex_coord_1;
        let _e231 = textureSample(wired_bindless_images[(_e218 & 4095u)], wired_bindless_samplers[((_e224 >> bitcast<u32>(12i)) & 255u)], _e229.xy);
        let _e233 = unnamed.fogColor;
        fog = (_e231 * _e233);
    }
    param_56 = 0u;
    let _e235 = frag_tex_coord0_1;
    param_57 = _e235;
    param_58 = 0i;
    let _e236 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor0_ = _e236;
    let _e237 = sampledColor0_;
    color0_ = _e237;
    let _e238 = color0_;
    base = _e238;
    let _e239 = color0_;
    base = _e239;
    let _e240 = base;
    param_59 = _e240.xyz;
    let _e242 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_59));
    base[0u] = _e242.x;
    base[1u] = _e242.y;
    base[2u] = _e242.z;
    phi_1454_ = override_type_3_1;
    if override_type_3_1 {
        let _e250 = unnamed.worldLightParams;
        phi_1454_ = any((_e250.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e255 = phi_1454_;
    if _e255 {
        let _e258 = unnamed.worldLightParams[1u];
        wetness = clamp(_e258, 0f, 1f);
        let _e262 = unnamed.worldLightParams[2u];
        frost = clamp(_e262, 0f, 1f);
        let _e264 = base;
        luminance = dot(_e264.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e267 = wetness;
        let _e269 = base;
        let _e271 = (_e269.xyz * mix(1f, 0.82f, _e267));
        base[0u] = _e271.x;
        base[1u] = _e271.y;
        base[2u] = _e271.z;
        let _e278 = base;
        let _e280 = luminance;
        let _e282 = luminance;
        let _e284 = luminance;
        let _e286 = frost;
        let _e289 = mix(_e278.xyz, vec3<f32>((_e280 * 0.88f), (_e282 * 0.94f), _e284), vec3((_e286 * 0.55f)));
        base[0u] = _e289.x;
        base[1u] = _e289.y;
        base[2u] = _e289.z;
    }
    let _e298 = unnamed.materialFactors[0u];
    if (_e298 >= 0f) {
        let _e301 = unnamed.materialBaseColor;
        let _e302 = base;
        base = (_e302 * _e301);
    }
    let _e304 = color0_;
    let _e307 = unnamed.emissionRadiance;
    let _e310 = base;
    let _e312 = (_e310.xyz + (_e304.xyz * _e307.xyz));
    base[0u] = _e312.x;
    base[1u] = _e312.y;
    base[2u] = _e312.z;
    let _e319 = wired_advanced_fog_enabled_u0028_();
    if _e319 {
        let _e320 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e320;
        if override_type_3_2 {
            let _e321 = fogAmount;
            let _e323 = base;
            let _e325 = (_e323.xyz * (1f - _e321));
            base[0u] = _e325.x;
            base[1u] = _e325.y;
            base[2u] = _e325.z;
        } else {
            if override_type_3_3 {
                let _e332 = fogAmount;
                let _e334 = base;
                base = (_e334 * (1f - _e332));
            } else {
                if override_type_3_4 {
                    let _e336 = fogAmount;
                    let _e339 = base[3u];
                    base[3u] = (_e339 * (1f - _e336));
                } else {
                    let _e342 = base;
                    let _e345 = unnamed.advancedFogColorDensity;
                    let _e347 = fogAmount;
                    let _e349 = mix(_e342.xyz, _e345.xyz, vec3(_e347));
                    base[0u] = _e349.x;
                    base[1u] = _e349.y;
                    base[2u] = _e349.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e356 = base;
            let _e359 = fog[3u];
            let _e361 = (_e356.xyz * (1f - _e359));
            base[0u] = _e361.x;
            base[1u] = _e361.y;
            base[2u] = _e361.z;
        } else {
            if override_type_3_6 {
                let _e368 = base;
                let _e370 = fog[3u];
                base = (_e368 * (1f - _e370));
            } else {
                if override_type_3_7 {
                    let _e374 = base[3u];
                    let _e376 = fog[3u];
                    base[3u] = (_e374 * (1f - _e376));
                } else {
                    let _e380 = base;
                    let _e381 = fog;
                    let _e383 = fog[3u];
                    base = mix(_e380, _e381, vec4(_e383));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e387 = base[3u];
        if (_e387 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e389 = base;
            let _e391 = base;
            if (dot(_e389.xyz, _e391.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e395 = base;
    out_color = _e395;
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
