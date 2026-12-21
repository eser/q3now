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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e142 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e142 + 0.5f));
    let _e147 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e149 = fogType;
    let _e152 = fogType;
    return (((_e147 > 0.5f) && (_e149 >= 1i)) && (_e152 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e142 = wired_advanced_fog_enabled_u0028_();
    if !(_e142) {
        return 0f;
    }
    let _e145 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e145, 0.000001f));
    let _e150 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e150 + 0.5f));
    let _e153 = fogType_1;
    if (_e153 == 1i) {
        let _e157 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e157 <= 0f) {
            return 0f;
        }
        let _e159 = viewDepth;
        let _e162 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e159 / _e162), 0f, 1f);
    }
    let _e167 = unnamed.advancedFogColorDensity[3u];
    let _e169 = viewDepth;
    opticalDepth = (max(_e167, 0f) * _e169);
    let _e171 = fogType_1;
    if (_e171 == 2i) {
        let _e173 = opticalDepth;
        return clamp((1f - exp(-(_e173))), 0f, 1f);
    }
    let _e178 = opticalDepth;
    let _e179 = opticalDepth;
    return clamp((1f - exp(-((_e178 * _e179)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e146 = (*worldDepth);
    let _e147 = (*receiver);
    let _e148 = (*bias);
    world = select(1f, 0.88f, (_e146 < (_e147 - _e148)));
    let _e152 = world;
    let _e153 = (*shell);
    let _e154 = world;
    filtered = (_e152 + ((_e153 - _e154) * 0.35f));
    let _e158 = (*opaque);
    let _e159 = filtered;
    let _e161 = (*opaque);
    let _e162 = filtered;
    return select(_e162, _e161, (_e158 < _e159));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_368_: bool;

    let _e146 = (*receiver_1);
    let _e147 = (*bias_1);
    z = (_e146 - _e147);
    let _e149 = (*worldDepth_1);
    let _e150 = z;
    world_1 = select(1f, 0.88f, (_e149 < _e150));
    let _e153 = (*modelDepth);
    let _e154 = z;
    let _e155 = (_e153 >= _e154);
    phi_368_ = _e155;
    if !(_e155) {
        let _e157 = (*worldDepth_1);
        let _e158 = (*modelDepth);
        let _e160 = (*worldDepth_1);
        let _e161 = z;
        phi_368_ = ((_e157 > _e158) && (_e160 < _e161));
    }
    let _e165 = phi_368_;
    if _e165 {
        let _e166 = world_1;
        return _e166;
    }
    let _e167 = (*receiver_1);
    let _e168 = (*modelDepth);
    gap = ((_e167 - _e168) * 8192f);
    let _e171 = world_1;
    let _e172 = gap;
    return (_e171 * (0.48f + (0.52f * smoothstep(80f, 112f, _e172))));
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

    let _e175 = (*receiver_2);
    let _e176 = (*bias_2);
    z_1 = (_e175 - _e176);
    let _e178 = (*d00_);
    let _e179 = z_1;
    let _e181 = (*d10_);
    let _e182 = z_1;
    let _e185 = (*d01_);
    let _e186 = z_1;
    let _e189 = (*d11_);
    let _e190 = z_1;
    if ((((_e178 >= _e179) && (_e181 >= _e182)) && (_e185 >= _e186)) && (_e189 >= _e190)) {
        let _e193 = (*worldDepth_2);
        let _e194 = z_1;
        return select(1f, 0.88f, (_e193 < _e194));
    }
    let _e197 = (*worldDepth_2);
    param = _e197;
    let _e198 = (*d00_);
    param_1 = _e198;
    let _e199 = (*receiver_2);
    param_2 = _e199;
    let _e200 = (*bias_2);
    param_3 = _e200;
    let _e201 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e201;
    let _e202 = (*worldDepth_2);
    param_4 = _e202;
    let _e203 = (*d10_);
    param_5 = _e203;
    let _e204 = (*receiver_2);
    param_6 = _e204;
    let _e205 = (*bias_2);
    param_7 = _e205;
    let _e206 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e206;
    let _e207 = (*worldDepth_2);
    param_8 = _e207;
    let _e208 = (*d01_);
    param_9 = _e208;
    let _e209 = (*receiver_2);
    param_10 = _e209;
    let _e210 = (*bias_2);
    param_11 = _e210;
    let _e211 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e211;
    let _e212 = (*worldDepth_2);
    param_12 = _e212;
    let _e213 = (*d11_);
    param_13 = _e213;
    let _e214 = (*receiver_2);
    param_14 = _e214;
    let _e215 = (*bias_2);
    param_15 = _e215;
    let _e216 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e216;
    let _e217 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e217);
    let _e219 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e219);
    let _e221 = a;
    let _e222 = b;
    let _e223 = a;
    let _e225 = (*x);
    row0_ = (_e221 + ((_e222 - _e223) * _e225));
    let _e228 = c;
    let _e229 = d;
    let _e230 = c;
    let _e232 = (*x);
    row1_ = (_e228 + ((_e229 - _e230) * _e232));
    let _e235 = row0_;
    let _e236 = row1_;
    let _e237 = row0_;
    let _e239 = (*y);
    mean = (_e235 + ((_e236 - _e237) * _e239));
    let _e242 = a;
    let _e243 = a;
    let _e245 = b;
    let _e246 = b;
    let _e248 = a;
    let _e249 = a;
    let _e252 = (*x);
    sq0_ = ((_e242 * _e243) + (((_e245 * _e246) - (_e248 * _e249)) * _e252));
    let _e255 = c;
    let _e256 = c;
    let _e258 = d;
    let _e259 = d;
    let _e261 = c;
    let _e262 = c;
    let _e265 = (*x);
    sq1_ = ((_e255 * _e256) + (((_e258 * _e259) - (_e261 * _e262)) * _e265));
    let _e268 = sq0_;
    let _e269 = sq1_;
    let _e270 = sq0_;
    let _e272 = (*y);
    let _e275 = mean;
    let _e276 = mean;
    variance = ((_e268 + ((_e269 - _e270) * _e272)) - (_e275 * _e276));
    let _e279 = mean;
    let _e280 = variance;
    return (_e279 - (1.75f * _e280));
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

    let _e153 = (*q);
    let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
    let _e160 = (*q);
    let _e161 = (_e160 + vec3<i32>(1i, 0i, 0i));
    let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
    let _e168 = (*q);
    let _e169 = (_e168 + vec3<i32>(0i, 1i, 0i));
    let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
    let _e176 = (*q);
    let _e177 = (_e176 + vec3<i32>(1i, 1i, 0i));
    let _e183 = textureLoad(shadowMap, vec2<i32>(_e177.x, _e177.y), i32(_e177.z), 0i);
    let _e184 = (*world_2);
    param_16 = _e184;
    param_17 = _e159.x;
    param_18 = _e167.x;
    param_19 = _e175.x;
    param_20 = _e183.x;
    let _e190 = (*f)[0u];
    param_21 = _e190;
    let _e192 = (*f)[1u];
    param_22 = _e192;
    let _e193 = (*z_2);
    param_23 = _e193;
    let _e194 = (*bias_3);
    param_24 = _e194;
    let _e195 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e195;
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
        let _e167 = c_1;
        if (_e167 < 3i) {
            let _e169 = c_1;
            let _e172 = unnamed.cascadeMVP[_e169];
            let _e173 = (*worldPos);
            p = (_e172 * vec4<f32>(_e173.x, _e173.y, _e173.z, 1f)).xyz;
            let _e181 = p[0u];
            let _e184 = p[1u];
            let _e187 = (max(abs(_e181), abs(_e184)) >= 0.99f);
            phi_642_ = _e187;
            if !(_e187) {
                let _e190 = p[2u];
                phi_642_ = (_e190 <= 0f);
            }
            let _e193 = phi_642_;
            phi_649_ = _e193;
            if !(_e193) {
                let _e196 = p[2u];
                phi_649_ = (_e196 >= 1f);
            }
            let _e199 = phi_649_;
            if _e199 {
                continue;
            }
            let _e200 = c_1;
            (*outCascade) = _e200;
            let _e201 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e201).y;
            let _e204 = p;
            let _e208 = edge;
            texel = ((_e204.xy + vec2(1f)) * (0.5f * f32(_e208)));
            let _e212 = texel;
            let _e213 = vec2<i32>(_e212);
            let _e214 = c_1;
            let _e217 = vec3<i32>(_e213.x, _e213.y, _e214);
            let _e223 = textureLoad(shadowMap, vec2<i32>(_e217.x, _e217.y), i32(_e217.z), 0i);
            world_3 = _e223.x;
            let _e225 = texel;
            let _e228 = vec2<i32>((_e225 - vec2(0.5f)));
            let _e229 = c_1;
            let _e233 = edge;
            q_1 = (vec3<i32>(_e228.x, _e228.y, _e229) + vec3<i32>(_e233, 0i, 0i));
            let _e236 = texel;
            f_1 = fract((_e236 - vec2(0.5f)));
            let _e240 = c_1;
            let _e241 = c_1;
            bias_4 = ((1.5f + (f32((_e240 * _e241)) * 2f)) / 8192f);
            let _e247 = q_1;
            param_25 = _e247;
            let _e248 = f_1;
            param_26 = _e248;
            let _e249 = world_3;
            param_27 = _e249;
            let _e251 = p[2u];
            param_28 = _e251;
            let _e252 = bias_4;
            param_29 = _e252;
            let _e253 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e253;
            let _e256 = unnamed.cascadeSplits[3u];
            if (_e256 <= 0f) {
                let _e258 = opaque_1;
                return _e258;
            }
            let _e259 = q_1;
            let _e260 = edge;
            param_30 = (_e259 + vec3<i32>(_e260, 0i, 0i));
            let _e263 = f_1;
            param_31 = _e263;
            let _e264 = world_3;
            param_32 = _e264;
            let _e266 = p[2u];
            param_33 = _e266;
            let _e267 = bias_4;
            param_34 = _e267;
            let _e268 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e268;
            let _e269 = opaque_1;
            param_35 = _e269;
            let _e270 = shell_1;
            param_36 = _e270;
            let _e271 = world_3;
            param_37 = _e271;
            let _e273 = p[2u];
            param_38 = _e273;
            let _e274 = bias_4;
            param_39 = _e274;
            let _e275 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e275;
        } else {
            break;
        }
        continuing {
            let _e276 = c_1;
            c_1 = (_e276 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e145 = (*rgb);
    let _e146 = shadowData_1;
    param_40 = _e146.xyz;
    let _e149 = shadowData_1[3u];
    param_41 = _e149;
    let _e150 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e151 = param_42;
    ignoredCascade = _e151;
    return (_e145 * _e150);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e140 = (*staticLighting);
    return (_e140 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;

    param_43 = lightmap_slot;
    let _e143 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e143) {
        let _e145 = (*rgb_1);
        return _e145;
    }
    if override_type_3_ {
        let _e146 = (*rgb_1);
        param_44 = _e146;
        let _e147 = frag_tex_coord0_1;
        param_45 = _e147;
        let _e148 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e148;
    }
    let _e149 = (*rgb_1);
    return _e149;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e142 = (*rgb_2);
    let _e145 = unnamed.worldLightParams[0u];
    boosted = (_e142 * _e145);
    let _e148 = boosted[0u];
    let _e150 = boosted[1u];
    let _e152 = boosted[2u];
    peak = max(_e148, max(_e150, _e152));
    let _e155 = peak;
    if (_e155 > 1f) {
        let _e157 = peak;
        let _e158 = boosted;
        boosted = (_e158 / vec3(_e157));
    }
    let _e161 = boosted;
    return _e161;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e143 = (*c_2);
    (*c_2) = max(_e143, vec3<f32>(0f, 0f, 0f));
    let _e145 = (*c_2);
    cutoff = (_e145 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e147 = (*c_2);
    lo = (_e147 / vec3(12.92f));
    let _e150 = (*c_2);
    hi = pow(((_e150 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e155 = hi;
    let _e156 = lo;
    let _e157 = cutoff;
    return mix(_e155, _e156, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e157));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;

    let _e145 = (*role);
    let _e147 = (*role);
    let _e152 = unnamed.packed_indices[(_e145 / 4u)][(_e147 % 4u)];
    let _e155 = (*role);
    let _e157 = (*role);
    let _e162 = unnamed.packed_indices[(_e155 / 4u)][(_e157 % 4u)];
    let _e167 = (*uv);
    let _e168 = textureSample(wired_bindless_images[(_e152 & 4095u)], wired_bindless_samplers[((_e162 >> bitcast<u32>(12i)) & 255u)], _e167);
    c_3 = _e168;
    let _e169 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e169))) == 0i) {
        let _e174 = c_3;
        param_46 = _e174.xyz;
        let _e176 = sRGBToLinear_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e176.x;
        c_3[1u] = _e176.y;
        c_3[2u] = _e176.z;
    }
    let _e183 = (*slot);
    if (lightmap_slot == (_e183 + 1i)) {
        let _e186 = c_3;
        param_47 = _e186.xyz;
        let _e188 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e188.x;
        c_3[1u] = _e188.y;
        c_3[2u] = _e188.z;
    }
    let _e195 = c_3;
    return _e195;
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

    let _e207 = (*lower);
    lo_1 = _e207.xyz;
    let _e209 = (*upper);
    hi_1 = _e209.xyz;
    let _e211 = (*ray);
    let _e214 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e211)) / max(abs(_e214), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e218 = lo_1;
    let _e219 = (*eye);
    let _e221 = inv;
    a_1 = ((_e218 - _e219) * _e221);
    let _e223 = hi_1;
    let _e224 = (*eye);
    let _e226 = inv;
    b_1 = ((_e223 - _e224) * _e226);
    let _e228 = a_1;
    let _e229 = b_1;
    nearT = min(_e228, _e229);
    let _e231 = a_1;
    let _e232 = b_1;
    farT = max(_e231, _e232);
    let _e235 = nearT[0u];
    let _e237 = nearT[1u];
    let _e239 = nearT[2u];
    enter = max(0f, max(_e235, max(_e237, _e239)));
    let _e244 = farT[0u];
    let _e246 = farT[1u];
    let _e248 = farT[2u];
    leave = min(1f, min(_e244, min(_e246, _e248)));
    let _e252 = leave;
    let _e253 = enter;
    if (_e252 <= _e253) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e256 = (*lower)[3u];
    let _e258 = scale;
    p_1 = floor((vec4(_e256) / _e258));
    let _e262 = (*upper)[3u];
    let _e264 = scale;
    q_2 = floor((vec4(_e262) / _e264));
    let _e267 = p_1;
    let _e268 = p_1;
    p_1 = ((_e267 - (floor((_e268 / vec4(64f))) * 64f)) / vec4(63f));
    let _e276 = q_2;
    let _e277 = q_2;
    q_2 = ((_e276 - (floor((_e277 / vec4(64f))) * 64f)) / vec4(63f));
    let _e285 = hi_1;
    let _e286 = lo_1;
    extent = ((_e285 - _e286) + vec3<f32>(0f, 0f, 128f));
    let _e289 = lo_1;
    let _e290 = p_1;
    let _e292 = extent;
    lightA = (_e289 + (_e290.xyz * _e292));
    let _e295 = lo_1;
    let _e296 = q_2;
    let _e298 = extent;
    lightB = (_e295 + (_e296.xyz * _e298));
    let _e302 = hi_1[2u];
    let _e304 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e302 - _e304) * 0.4f)));
    let _e309 = (*ray);
    distanceToSurface = max(length(_e309), 0.0001f);
    let _e312 = (*ray);
    let _e313 = distanceToSurface;
    direction = (_e312 / vec3(_e313));
    let _e316 = leave;
    let _e317 = enter;
    strideT = ((_e316 - _e317) * 0.25f);
    let _e320 = distanceToSurface;
    let _e321 = strideT;
    let _e323 = (*extinction);
    stepStops = ((_e320 * _e321) * _e323);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e325 = lo_1;
    let _e326 = (*lamp);
    let _e329 = (*lamp)[3u];
    gridLo = max(_e325, (_e326.xyz - vec3(_e329)));
    let _e333 = hi_1;
    let _e334 = (*lamp);
    let _e337 = (*lamp)[3u];
    gridHi = min(_e333, (_e334.xyz + vec3(_e337)));
    let _e341 = gridHi;
    let _e342 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e341 - _e342), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e346 = i;
        if (_e346 < 4i) {
            let _e348 = (*eye);
            let _e349 = (*ray);
            let _e350 = enter;
            let _e351 = i;
            let _e354 = strideT;
            pos = (_e348 + (_e349 * (_e350 + ((f32(_e351) + 0.5f) * _e354))));
            let _e360 = hi_1[2u];
            let _e362 = pos[2u];
            height = max((_e360 - _e362), 0f);
            let _e365 = pos;
            fold = sin(dot(_e365, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e368 = fold;
            let _e369 = pos;
            let _e371 = fold;
            strata = (_e368 * sin((dot(_e369, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e371)));
            let _e375 = height;
            let _e376 = strata;
            layer = max(0f, (_e375 * (1f + (0.32f * _e376))));
            let _e381 = edge_1;
            let _e382 = layer;
            let _e384 = height;
            let _e390 = strata;
            density = ((smoothstep(0f, _e381, _e382) * (0.78f + (0.42f * min((_e384 / 64f), 1f)))) * (1f + (0.22f * _e390)));
            let _e394 = transmission;
            let _e395 = stepStops;
            let _e397 = density;
            nextT = (_e394 * exp2((-(_e395) * _e397)));
            let _e401 = lightA;
            let _e402 = pos;
            da = (_e401 - _e402);
            let _e404 = lightB;
            let _e405 = pos;
            db = (_e404 - _e405);
            let _e407 = da;
            let _e408 = da;
            fallA = (16384f / (16384f + dot(_e407, _e408)));
            let _e412 = db;
            let _e413 = db;
            fallB = (16384f / (16384f + dot(_e412, _e413)));
            let _e418 = p_1[3u];
            let _e419 = fallA;
            let _e421 = direction;
            let _e422 = da;
            let _e425 = fallA;
            let _e432 = q_2[3u];
            let _e433 = fallB;
            let _e435 = direction;
            let _e436 = db;
            let _e439 = fallB;
            direct = (((_e418 * _e419) * (1f + (((0.65f * dot(_e421, _e422)) * sqrt(_e425)) / 128f))) + ((_e432 * _e433) * (1f + (((0.65f * dot(_e435, _e436)) * sqrt(_e439)) / 128f))));
            let _e447 = p_1[3u];
            let _e449 = q_2[3u];
            let _e453 = direct;
            source = ((1f - (0.12f * max(_e447, _e449))) + (1.1f * _e453));
            let _e456 = transmission;
            let _e457 = nextT;
            let _e459 = source;
            let _e461 = scatter;
            scatter = (_e461 + ((_e456 - _e457) * _e459));
            let _e463 = (*lamp);
            let _e465 = pos;
            toLamp = (_e463.xyz - _e465);
            let _e467 = toLamp;
            let _e468 = toLamp;
            d2_ = dot(_e467, _e468);
            let _e471 = (*lamp)[3u];
            let _e472 = (_e471 > 0f);
            phi_1159_ = _e472;
            if _e472 {
                let _e473 = d2_;
                let _e475 = (*lamp)[3u];
                let _e477 = (*lamp)[3u];
                phi_1159_ = (_e473 < (_e475 * _e477));
            }
            let _e481 = phi_1159_;
            if _e481 {
                let _e482 = pos;
                let _e483 = gridLo;
                let _e485 = gridScale;
                uv_1 = clamp((((_e482 - _e483) * _e485) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e489 = uv_1;
                cell = min(floor(_e489), vec3<f32>(6f, 6f, 1f));
                let _e492 = uv_1;
                let _e493 = cell;
                w = (_e492 - _e493);
                let _e496 = cell[0u];
                x_1 = i32(_e496);
                let _e498 = x_1;
                if (_e498 < 4i) {
                    let _e500 = x_1;
                    let _e503 = (*maskA)[(_e500 & 3i)];
                    local = _e503;
                } else {
                    let _e504 = x_1;
                    let _e507 = (*maskB)[(_e504 & 3i)];
                    local = _e507;
                }
                let _e508 = local;
                a0_ = _e508;
                let _e509 = x_1;
                if (_e509 < 3i) {
                    let _e511 = x_1;
                    let _e515 = (*maskA)[((_e511 + 1i) & 3i)];
                    local_1 = _e515;
                } else {
                    let _e516 = x_1;
                    let _e520 = (*maskB)[((_e516 + 1i) & 3i)];
                    local_1 = _e520;
                }
                let _e521 = local_1;
                a1_ = _e521;
                let _e522 = a0_;
                let _e523 = a1_;
                let _e524 = a0_;
                let _e525 = a1_;
                let _e528 = cell[1u];
                let _e531 = cell[2u];
                packedBits = ((vec4<f32>(_e522, _e523, _e524, _e525) * exp2((-(_e528) - (8f * _e531)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e537 = packedBits;
                bits = floor(_e537);
                let _e539 = bits;
                shifted = floor((_e539 * 0.5f));
                let _e542 = bits;
                let _e543 = shifted;
                let _e546 = shifted;
                let _e547 = shifted;
                let _e553 = w[1u];
                vis = mix((_e542 - (_e543 * 2f)), (_e546 - (floor((_e547 * 0.5f)) * 2f)), vec4(_e553));
                let _e556 = vis;
                let _e558 = vis;
                let _e561 = w[0u];
                slices = mix(_e556.xz, _e558.yw, vec2(_e561));
                let _e565 = slices[0u];
                let _e567 = slices[1u];
                let _e569 = w[2u];
                visibility = mix(_e565, _e567, _e569);
                let _e571 = d2_;
                let _e573 = (*lamp)[3u];
                let _e575 = (*lamp)[3u];
                radial = (1f - (_e571 / (_e573 * _e575)));
                let _e579 = direction;
                let _e580 = toLamp;
                let _e582 = d2_;
                mu = (dot(_e579, _e580) / sqrt((_e582 + 64f)));
                let _e586 = mu;
                denom = (1.2025f - (0.9f * _e586));
                let _e589 = denom;
                let _e590 = denom;
                phase = (0.7975f / (_e589 * sqrt(_e590)));
                let _e594 = transmission;
                let _e595 = nextT;
                let _e597 = visibility;
                let _e599 = radial;
                let _e601 = radial;
                let _e603 = phase;
                let _e605 = shaft;
                shaft = (_e605 + (((((_e594 - _e595) * _e597) * _e599) * _e601) * _e603));
            }
            let _e607 = nextT;
            transmission = _e607;
            continue;
        } else {
            break;
        }
        continuing {
            let _e608 = i;
            i = (_e608 + 1i);
        }
    }
    let _e610 = transmission;
    let _e611 = scatter;
    let _e612 = shaft;
    return vec3<f32>(_e610, _e611, _e612);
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
    var frag_color0_: vec4<f32>;
    var param_56: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_57: u32;
    var param_58: vec2<f32>;
    var param_59: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_60: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1468_: bool;

    let _e165 = unnamed.fogEyeT[3u];
    if (_e165 > 0f) {
        let _e167 = fog_tex_coord_1;
        let _e169 = unnamed.fogEyeT;
        let _e173 = unnamed.fogEyeT;
        param_48 = _e173.xyz;
        param_49 = (_e167 - _e169.xyz);
        let _e176 = unnamed.fogDistanceVector;
        param_50 = _e176;
        let _e178 = unnamed.fogDepthVector;
        param_51 = _e178;
        let _e181 = unnamed.fogEyeT[3u];
        param_52 = _e181;
        let _e183 = unnamed.fogLamp;
        param_53 = _e183;
        let _e185 = unnamed.fogMaskA;
        param_54 = _e185;
        let _e187 = unnamed.fogMaskB;
        param_55 = _e187;
        let _e188 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_48), (&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55));
        transfer = _e188;
        let _e190 = transfer[0u];
        opacity = (1f - _e190);
        let _e193 = unnamed.fogColor;
        let _e196 = transfer[1u];
        let _e199 = unnamed.fogRgb;
        let _e202 = transfer[2u];
        let _e205 = opacity;
        let _e208 = (((_e193.xyz * _e196) + (_e199.xyz * _e202)) / vec3(max(_e205, 0.000001f)));
        let _e209 = opacity;
        let _e212 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e208.x, _e208.y, _e208.z, (_e209 * _e212));
    } else {
        let _e221 = unnamed.packed_indices[0i][3u];
        let _e227 = unnamed.packed_indices[0i][3u];
        let _e232 = fog_tex_coord_1;
        let _e234 = textureSample(wired_bindless_images[(_e221 & 4095u)], wired_bindless_samplers[((_e227 >> bitcast<u32>(12i)) & 255u)], _e232.xy);
        let _e236 = unnamed.fogColor;
        fog = (_e234 * _e236);
    }
    let _e238 = frag_color0In_1;
    param_56 = _e238.xyz;
    let _e240 = sRGBToLinear_u0028_vf3_u003b((&param_56));
    let _e242 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e240.x, _e240.y, _e240.z, _e242);
    param_57 = 0u;
    let _e247 = frag_tex_coord0_1;
    param_58 = _e247;
    param_59 = 0i;
    let _e248 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_57), (&param_58), (&param_59));
    sampledColor0_ = _e248;
    let _e249 = sampledColor0_;
    let _e250 = frag_color0_;
    color0_ = (_e249 * _e250);
    let _e252 = color0_;
    base = _e252;
    let _e253 = color0_;
    base = _e253;
    let _e254 = base;
    param_60 = _e254.xyz;
    let _e256 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_60));
    base[0u] = _e256.x;
    base[1u] = _e256.y;
    base[2u] = _e256.z;
    phi_1468_ = override_type_3_1;
    if override_type_3_1 {
        let _e264 = unnamed.worldLightParams;
        phi_1468_ = any((_e264.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e269 = phi_1468_;
    if _e269 {
        let _e272 = unnamed.worldLightParams[1u];
        wetness = clamp(_e272, 0f, 1f);
        let _e276 = unnamed.worldLightParams[2u];
        frost = clamp(_e276, 0f, 1f);
        let _e278 = base;
        luminance = dot(_e278.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e281 = wetness;
        let _e283 = base;
        let _e285 = (_e283.xyz * mix(1f, 0.82f, _e281));
        base[0u] = _e285.x;
        base[1u] = _e285.y;
        base[2u] = _e285.z;
        let _e292 = base;
        let _e294 = luminance;
        let _e296 = luminance;
        let _e298 = luminance;
        let _e300 = frost;
        let _e303 = mix(_e292.xyz, vec3<f32>((_e294 * 0.88f), (_e296 * 0.94f), _e298), vec3((_e300 * 0.55f)));
        base[0u] = _e303.x;
        base[1u] = _e303.y;
        base[2u] = _e303.z;
    }
    let _e312 = unnamed.materialFactors[0u];
    if (_e312 >= 0f) {
        let _e315 = unnamed.materialBaseColor;
        let _e316 = base;
        base = (_e316 * _e315);
    }
    let _e318 = color0_;
    let _e321 = unnamed.emissionRadiance;
    let _e324 = base;
    let _e326 = (_e324.xyz + (_e318.xyz * _e321.xyz));
    base[0u] = _e326.x;
    base[1u] = _e326.y;
    base[2u] = _e326.z;
    let _e333 = wired_advanced_fog_enabled_u0028_();
    if _e333 {
        let _e334 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e334;
        if override_type_3_2 {
            let _e335 = fogAmount;
            let _e337 = base;
            let _e339 = (_e337.xyz * (1f - _e335));
            base[0u] = _e339.x;
            base[1u] = _e339.y;
            base[2u] = _e339.z;
        } else {
            if override_type_3_3 {
                let _e346 = fogAmount;
                let _e348 = base;
                base = (_e348 * (1f - _e346));
            } else {
                if override_type_3_4 {
                    let _e350 = fogAmount;
                    let _e353 = base[3u];
                    base[3u] = (_e353 * (1f - _e350));
                } else {
                    let _e356 = base;
                    let _e359 = unnamed.advancedFogColorDensity;
                    let _e361 = fogAmount;
                    let _e363 = mix(_e356.xyz, _e359.xyz, vec3(_e361));
                    base[0u] = _e363.x;
                    base[1u] = _e363.y;
                    base[2u] = _e363.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e370 = base;
            let _e373 = fog[3u];
            let _e375 = (_e370.xyz * (1f - _e373));
            base[0u] = _e375.x;
            base[1u] = _e375.y;
            base[2u] = _e375.z;
        } else {
            if override_type_3_6 {
                let _e382 = base;
                let _e384 = fog[3u];
                base = (_e382 * (1f - _e384));
            } else {
                if override_type_3_7 {
                    let _e388 = base[3u];
                    let _e390 = fog[3u];
                    base[3u] = (_e388 * (1f - _e390));
                } else {
                    let _e394 = base;
                    let _e395 = fog;
                    let _e397 = fog[3u];
                    base = mix(_e394, _e395, vec4(_e397));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e401 = base[3u];
        if (_e401 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e403 = base;
            let _e405 = base;
            if (dot(_e403.xyz, _e405.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e409 = base;
    out_color = _e409;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e11 = out_color;
    return _e11;
}
