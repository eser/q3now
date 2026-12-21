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
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e149 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e149 + 0.5f));
    let _e154 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e156 = fogType;
    let _e159 = fogType;
    return (((_e154 > 0.5f) && (_e156 >= 1i)) && (_e159 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e149 = wired_advanced_fog_enabled_u0028_();
    if !(_e149) {
        return 0f;
    }
    let _e152 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e152, 0.000001f));
    let _e157 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e157 + 0.5f));
    let _e160 = fogType_1;
    if (_e160 == 1i) {
        let _e164 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e164 <= 0f) {
            return 0f;
        }
        let _e166 = viewDepth;
        let _e169 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e166 / _e169), 0f, 1f);
    }
    let _e174 = unnamed.advancedFogColorDensity[3u];
    let _e176 = viewDepth;
    opticalDepth = (max(_e174, 0f) * _e176);
    let _e178 = fogType_1;
    if (_e178 == 2i) {
        let _e180 = opticalDepth;
        return clamp((1f - exp(-(_e180))), 0f, 1f);
    }
    let _e185 = opticalDepth;
    let _e186 = opticalDepth;
    return clamp((1f - exp(-((_e185 * _e186)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e153 = (*worldDepth);
    let _e154 = (*receiver);
    let _e155 = (*bias);
    world = select(1f, 0.88f, (_e153 < (_e154 - _e155)));
    let _e159 = world;
    let _e160 = (*shell);
    let _e161 = world;
    filtered = (_e159 + ((_e160 - _e161) * 0.35f));
    let _e165 = (*opaque);
    let _e166 = filtered;
    let _e168 = (*opaque);
    let _e169 = filtered;
    return select(_e169, _e168, (_e165 < _e166));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_368_: bool;

    let _e153 = (*receiver_1);
    let _e154 = (*bias_1);
    z = (_e153 - _e154);
    let _e156 = (*worldDepth_1);
    let _e157 = z;
    world_1 = select(1f, 0.88f, (_e156 < _e157));
    let _e160 = (*modelDepth);
    let _e161 = z;
    let _e162 = (_e160 >= _e161);
    phi_368_ = _e162;
    if !(_e162) {
        let _e164 = (*worldDepth_1);
        let _e165 = (*modelDepth);
        let _e167 = (*worldDepth_1);
        let _e168 = z;
        phi_368_ = ((_e164 > _e165) && (_e167 < _e168));
    }
    let _e172 = phi_368_;
    if _e172 {
        let _e173 = world_1;
        return _e173;
    }
    let _e174 = (*receiver_1);
    let _e175 = (*modelDepth);
    gap = ((_e174 - _e175) * 8192f);
    let _e178 = world_1;
    let _e179 = gap;
    return (_e178 * (0.48f + (0.52f * smoothstep(80f, 112f, _e179))));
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

    let _e182 = (*receiver_2);
    let _e183 = (*bias_2);
    z_1 = (_e182 - _e183);
    let _e185 = (*d00_);
    let _e186 = z_1;
    let _e188 = (*d10_);
    let _e189 = z_1;
    let _e192 = (*d01_);
    let _e193 = z_1;
    let _e196 = (*d11_);
    let _e197 = z_1;
    if ((((_e185 >= _e186) && (_e188 >= _e189)) && (_e192 >= _e193)) && (_e196 >= _e197)) {
        let _e200 = (*worldDepth_2);
        let _e201 = z_1;
        return select(1f, 0.88f, (_e200 < _e201));
    }
    let _e204 = (*worldDepth_2);
    param = _e204;
    let _e205 = (*d00_);
    param_1 = _e205;
    let _e206 = (*receiver_2);
    param_2 = _e206;
    let _e207 = (*bias_2);
    param_3 = _e207;
    let _e208 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e208;
    let _e209 = (*worldDepth_2);
    param_4 = _e209;
    let _e210 = (*d10_);
    param_5 = _e210;
    let _e211 = (*receiver_2);
    param_6 = _e211;
    let _e212 = (*bias_2);
    param_7 = _e212;
    let _e213 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e213;
    let _e214 = (*worldDepth_2);
    param_8 = _e214;
    let _e215 = (*d01_);
    param_9 = _e215;
    let _e216 = (*receiver_2);
    param_10 = _e216;
    let _e217 = (*bias_2);
    param_11 = _e217;
    let _e218 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e218;
    let _e219 = (*worldDepth_2);
    param_12 = _e219;
    let _e220 = (*d11_);
    param_13 = _e220;
    let _e221 = (*receiver_2);
    param_14 = _e221;
    let _e222 = (*bias_2);
    param_15 = _e222;
    let _e223 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e223;
    let _e224 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e224);
    let _e226 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e226);
    let _e228 = a;
    let _e229 = b;
    let _e230 = a;
    let _e232 = (*x);
    row0_ = (_e228 + ((_e229 - _e230) * _e232));
    let _e235 = c;
    let _e236 = d;
    let _e237 = c;
    let _e239 = (*x);
    row1_ = (_e235 + ((_e236 - _e237) * _e239));
    let _e242 = row0_;
    let _e243 = row1_;
    let _e244 = row0_;
    let _e246 = (*y);
    mean = (_e242 + ((_e243 - _e244) * _e246));
    let _e249 = a;
    let _e250 = a;
    let _e252 = b;
    let _e253 = b;
    let _e255 = a;
    let _e256 = a;
    let _e259 = (*x);
    sq0_ = ((_e249 * _e250) + (((_e252 * _e253) - (_e255 * _e256)) * _e259));
    let _e262 = c;
    let _e263 = c;
    let _e265 = d;
    let _e266 = d;
    let _e268 = c;
    let _e269 = c;
    let _e272 = (*x);
    sq1_ = ((_e262 * _e263) + (((_e265 * _e266) - (_e268 * _e269)) * _e272));
    let _e275 = sq0_;
    let _e276 = sq1_;
    let _e277 = sq0_;
    let _e279 = (*y);
    let _e282 = mean;
    let _e283 = mean;
    variance = ((_e275 + ((_e276 - _e277) * _e279)) - (_e282 * _e283));
    let _e286 = mean;
    let _e287 = variance;
    return (_e286 - (1.75f * _e287));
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

    let _e160 = (*q);
    let _e166 = textureLoad(shadowMap, vec2<i32>(_e160.x, _e160.y), i32(_e160.z), 0i);
    let _e167 = (*q);
    let _e168 = (_e167 + vec3<i32>(1i, 0i, 0i));
    let _e174 = textureLoad(shadowMap, vec2<i32>(_e168.x, _e168.y), i32(_e168.z), 0i);
    let _e175 = (*q);
    let _e176 = (_e175 + vec3<i32>(0i, 1i, 0i));
    let _e182 = textureLoad(shadowMap, vec2<i32>(_e176.x, _e176.y), i32(_e176.z), 0i);
    let _e183 = (*q);
    let _e184 = (_e183 + vec3<i32>(1i, 1i, 0i));
    let _e190 = textureLoad(shadowMap, vec2<i32>(_e184.x, _e184.y), i32(_e184.z), 0i);
    let _e191 = (*world_2);
    param_16 = _e191;
    param_17 = _e166.x;
    param_18 = _e174.x;
    param_19 = _e182.x;
    param_20 = _e190.x;
    let _e197 = (*f)[0u];
    param_21 = _e197;
    let _e199 = (*f)[1u];
    param_22 = _e199;
    let _e200 = (*z_2);
    param_23 = _e200;
    let _e201 = (*bias_3);
    param_24 = _e201;
    let _e202 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e202;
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
        let _e174 = c_1;
        if (_e174 < 3i) {
            let _e176 = c_1;
            let _e179 = unnamed.cascadeMVP[_e176];
            let _e180 = (*worldPos);
            p = (_e179 * vec4<f32>(_e180.x, _e180.y, _e180.z, 1f)).xyz;
            let _e188 = p[0u];
            let _e191 = p[1u];
            let _e194 = (max(abs(_e188), abs(_e191)) >= 0.99f);
            phi_642_ = _e194;
            if !(_e194) {
                let _e197 = p[2u];
                phi_642_ = (_e197 <= 0f);
            }
            let _e200 = phi_642_;
            phi_649_ = _e200;
            if !(_e200) {
                let _e203 = p[2u];
                phi_649_ = (_e203 >= 1f);
            }
            let _e206 = phi_649_;
            if _e206 {
                continue;
            }
            let _e207 = c_1;
            (*outCascade) = _e207;
            let _e208 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e208).y;
            let _e211 = p;
            let _e215 = edge;
            texel = ((_e211.xy + vec2(1f)) * (0.5f * f32(_e215)));
            let _e219 = texel;
            let _e220 = vec2<i32>(_e219);
            let _e221 = c_1;
            let _e224 = vec3<i32>(_e220.x, _e220.y, _e221);
            let _e230 = textureLoad(shadowMap, vec2<i32>(_e224.x, _e224.y), i32(_e224.z), 0i);
            world_3 = _e230.x;
            let _e232 = texel;
            let _e235 = vec2<i32>((_e232 - vec2(0.5f)));
            let _e236 = c_1;
            let _e240 = edge;
            q_1 = (vec3<i32>(_e235.x, _e235.y, _e236) + vec3<i32>(_e240, 0i, 0i));
            let _e243 = texel;
            f_1 = fract((_e243 - vec2(0.5f)));
            let _e247 = c_1;
            let _e248 = c_1;
            bias_4 = ((1.5f + (f32((_e247 * _e248)) * 2f)) / 8192f);
            let _e254 = q_1;
            param_25 = _e254;
            let _e255 = f_1;
            param_26 = _e255;
            let _e256 = world_3;
            param_27 = _e256;
            let _e258 = p[2u];
            param_28 = _e258;
            let _e259 = bias_4;
            param_29 = _e259;
            let _e260 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e260;
            let _e263 = unnamed.cascadeSplits[3u];
            if (_e263 <= 0f) {
                let _e265 = opaque_1;
                return _e265;
            }
            let _e266 = q_1;
            let _e267 = edge;
            param_30 = (_e266 + vec3<i32>(_e267, 0i, 0i));
            let _e270 = f_1;
            param_31 = _e270;
            let _e271 = world_3;
            param_32 = _e271;
            let _e273 = p[2u];
            param_33 = _e273;
            let _e274 = bias_4;
            param_34 = _e274;
            let _e275 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e275;
            let _e276 = opaque_1;
            param_35 = _e276;
            let _e277 = shell_1;
            param_36 = _e277;
            let _e278 = world_3;
            param_37 = _e278;
            let _e280 = p[2u];
            param_38 = _e280;
            let _e281 = bias_4;
            param_39 = _e281;
            let _e282 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e282;
        } else {
            break;
        }
        continuing {
            let _e283 = c_1;
            c_1 = (_e283 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e152 = (*rgb);
    let _e153 = shadowData_1;
    param_40 = _e153.xyz;
    let _e156 = shadowData_1[3u];
    param_41 = _e156;
    let _e157 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e158 = param_42;
    ignoredCascade = _e158;
    return (_e152 * _e157);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e147 = (*staticLighting);
    return (_e147 > 0i);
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
    let _e154 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e154) {
        let _e156 = (*rgb_1);
        return _e156;
    }
    if override_type_3_ {
        let _e157 = (*rgb_1);
        param_44 = _e157;
        let _e158 = frag_tex_coord0_1;
        param_45 = _e158;
        let _e159 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e159;
    }
    if override_type_3_1 {
        let _e160 = (*rgb_1);
        param_46 = _e160;
        let _e161 = frag_tex_coord1_1;
        param_47 = _e161;
        let _e162 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e162;
    }
    if override_type_3_2 {
        let _e163 = (*rgb_1);
        param_48 = _e163;
        let _e164 = frag_tex_coord2_1;
        param_49 = _e164;
        let _e165 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e165;
    }
    let _e166 = (*rgb_1);
    return _e166;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e149 = (*rgb_2);
    let _e152 = unnamed.worldLightParams[0u];
    boosted = (_e149 * _e152);
    let _e155 = boosted[0u];
    let _e157 = boosted[1u];
    let _e159 = boosted[2u];
    peak = max(_e155, max(_e157, _e159));
    let _e162 = peak;
    if (_e162 > 1f) {
        let _e164 = peak;
        let _e165 = boosted;
        boosted = (_e165 / vec3(_e164));
    }
    let _e168 = boosted;
    return _e168;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e150 = (*c_2);
    (*c_2) = max(_e150, vec3<f32>(0f, 0f, 0f));
    let _e152 = (*c_2);
    cutoff = (_e152 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e154 = (*c_2);
    lo = (_e154 / vec3(12.92f));
    let _e157 = (*c_2);
    hi = pow(((_e157 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e162 = hi;
    let _e163 = lo;
    let _e164 = cutoff;
    return mix(_e162, _e163, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e164));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e152 = (*role);
    let _e154 = (*role);
    let _e159 = unnamed.packed_indices[(_e152 / 4u)][(_e154 % 4u)];
    let _e162 = (*role);
    let _e164 = (*role);
    let _e169 = unnamed.packed_indices[(_e162 / 4u)][(_e164 % 4u)];
    let _e174 = (*uv);
    let _e175 = textureSample(wired_bindless_images[(_e159 & 4095u)], wired_bindless_samplers[((_e169 >> bitcast<u32>(12i)) & 255u)], _e174);
    c_3 = _e175;
    let _e176 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e176))) == 0i) {
        let _e181 = c_3;
        param_50 = _e181.xyz;
        let _e183 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_3[0u] = _e183.x;
        c_3[1u] = _e183.y;
        c_3[2u] = _e183.z;
    }
    let _e190 = (*slot);
    if (lightmap_slot == (_e190 + 1i)) {
        let _e193 = c_3;
        param_51 = _e193.xyz;
        let _e195 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_3[0u] = _e195.x;
        c_3[1u] = _e195.y;
        c_3[2u] = _e195.z;
    }
    let _e202 = c_3;
    return _e202;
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

    let _e214 = (*lower);
    lo_1 = _e214.xyz;
    let _e216 = (*upper);
    hi_1 = _e216.xyz;
    let _e218 = (*ray);
    let _e221 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e218)) / max(abs(_e221), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e225 = lo_1;
    let _e226 = (*eye);
    let _e228 = inv;
    a_1 = ((_e225 - _e226) * _e228);
    let _e230 = hi_1;
    let _e231 = (*eye);
    let _e233 = inv;
    b_1 = ((_e230 - _e231) * _e233);
    let _e235 = a_1;
    let _e236 = b_1;
    nearT = min(_e235, _e236);
    let _e238 = a_1;
    let _e239 = b_1;
    farT = max(_e238, _e239);
    let _e242 = nearT[0u];
    let _e244 = nearT[1u];
    let _e246 = nearT[2u];
    enter = max(0f, max(_e242, max(_e244, _e246)));
    let _e251 = farT[0u];
    let _e253 = farT[1u];
    let _e255 = farT[2u];
    leave = min(1f, min(_e251, min(_e253, _e255)));
    let _e259 = leave;
    let _e260 = enter;
    if (_e259 <= _e260) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e263 = (*lower)[3u];
    let _e265 = scale;
    p_1 = floor((vec4(_e263) / _e265));
    let _e269 = (*upper)[3u];
    let _e271 = scale;
    q_2 = floor((vec4(_e269) / _e271));
    let _e274 = p_1;
    let _e275 = p_1;
    p_1 = ((_e274 - (floor((_e275 / vec4(64f))) * 64f)) / vec4(63f));
    let _e283 = q_2;
    let _e284 = q_2;
    q_2 = ((_e283 - (floor((_e284 / vec4(64f))) * 64f)) / vec4(63f));
    let _e292 = hi_1;
    let _e293 = lo_1;
    extent = ((_e292 - _e293) + vec3<f32>(0f, 0f, 128f));
    let _e296 = lo_1;
    let _e297 = p_1;
    let _e299 = extent;
    lightA = (_e296 + (_e297.xyz * _e299));
    let _e302 = lo_1;
    let _e303 = q_2;
    let _e305 = extent;
    lightB = (_e302 + (_e303.xyz * _e305));
    let _e309 = hi_1[2u];
    let _e311 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e309 - _e311) * 0.4f)));
    let _e316 = (*ray);
    distanceToSurface = max(length(_e316), 0.0001f);
    let _e319 = (*ray);
    let _e320 = distanceToSurface;
    direction = (_e319 / vec3(_e320));
    let _e323 = leave;
    let _e324 = enter;
    strideT = ((_e323 - _e324) * 0.25f);
    let _e327 = distanceToSurface;
    let _e328 = strideT;
    let _e330 = (*extinction);
    stepStops = ((_e327 * _e328) * _e330);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e332 = lo_1;
    let _e333 = (*lamp);
    let _e336 = (*lamp)[3u];
    gridLo = max(_e332, (_e333.xyz - vec3(_e336)));
    let _e340 = hi_1;
    let _e341 = (*lamp);
    let _e344 = (*lamp)[3u];
    gridHi = min(_e340, (_e341.xyz + vec3(_e344)));
    let _e348 = gridHi;
    let _e349 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e348 - _e349), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e353 = i;
        if (_e353 < 4i) {
            let _e355 = (*eye);
            let _e356 = (*ray);
            let _e357 = enter;
            let _e358 = i;
            let _e361 = strideT;
            pos = (_e355 + (_e356 * (_e357 + ((f32(_e358) + 0.5f) * _e361))));
            let _e367 = hi_1[2u];
            let _e369 = pos[2u];
            height = max((_e367 - _e369), 0f);
            let _e372 = pos;
            fold = sin(dot(_e372, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e375 = fold;
            let _e376 = pos;
            let _e378 = fold;
            strata = (_e375 * sin((dot(_e376, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e378)));
            let _e382 = height;
            let _e383 = strata;
            layer = max(0f, (_e382 * (1f + (0.32f * _e383))));
            let _e388 = edge_1;
            let _e389 = layer;
            let _e391 = height;
            let _e397 = strata;
            density = ((smoothstep(0f, _e388, _e389) * (0.78f + (0.42f * min((_e391 / 64f), 1f)))) * (1f + (0.22f * _e397)));
            let _e401 = transmission;
            let _e402 = stepStops;
            let _e404 = density;
            nextT = (_e401 * exp2((-(_e402) * _e404)));
            let _e408 = lightA;
            let _e409 = pos;
            da = (_e408 - _e409);
            let _e411 = lightB;
            let _e412 = pos;
            db = (_e411 - _e412);
            let _e414 = da;
            let _e415 = da;
            fallA = (16384f / (16384f + dot(_e414, _e415)));
            let _e419 = db;
            let _e420 = db;
            fallB = (16384f / (16384f + dot(_e419, _e420)));
            let _e425 = p_1[3u];
            let _e426 = fallA;
            let _e428 = direction;
            let _e429 = da;
            let _e432 = fallA;
            let _e439 = q_2[3u];
            let _e440 = fallB;
            let _e442 = direction;
            let _e443 = db;
            let _e446 = fallB;
            direct = (((_e425 * _e426) * (1f + (((0.65f * dot(_e428, _e429)) * sqrt(_e432)) / 128f))) + ((_e439 * _e440) * (1f + (((0.65f * dot(_e442, _e443)) * sqrt(_e446)) / 128f))));
            let _e454 = p_1[3u];
            let _e456 = q_2[3u];
            let _e460 = direct;
            source = ((1f - (0.12f * max(_e454, _e456))) + (1.1f * _e460));
            let _e463 = transmission;
            let _e464 = nextT;
            let _e466 = source;
            let _e468 = scatter;
            scatter = (_e468 + ((_e463 - _e464) * _e466));
            let _e470 = (*lamp);
            let _e472 = pos;
            toLamp = (_e470.xyz - _e472);
            let _e474 = toLamp;
            let _e475 = toLamp;
            d2_ = dot(_e474, _e475);
            let _e478 = (*lamp)[3u];
            let _e479 = (_e478 > 0f);
            phi_1179_ = _e479;
            if _e479 {
                let _e480 = d2_;
                let _e482 = (*lamp)[3u];
                let _e484 = (*lamp)[3u];
                phi_1179_ = (_e480 < (_e482 * _e484));
            }
            let _e488 = phi_1179_;
            if _e488 {
                let _e489 = pos;
                let _e490 = gridLo;
                let _e492 = gridScale;
                uv_1 = clamp((((_e489 - _e490) * _e492) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e496 = uv_1;
                cell = min(floor(_e496), vec3<f32>(6f, 6f, 1f));
                let _e499 = uv_1;
                let _e500 = cell;
                w = (_e499 - _e500);
                let _e503 = cell[0u];
                x_1 = i32(_e503);
                let _e505 = x_1;
                if (_e505 < 4i) {
                    let _e507 = x_1;
                    let _e510 = (*maskA)[(_e507 & 3i)];
                    local = _e510;
                } else {
                    let _e511 = x_1;
                    let _e514 = (*maskB)[(_e511 & 3i)];
                    local = _e514;
                }
                let _e515 = local;
                a0_ = _e515;
                let _e516 = x_1;
                if (_e516 < 3i) {
                    let _e518 = x_1;
                    let _e522 = (*maskA)[((_e518 + 1i) & 3i)];
                    local_1 = _e522;
                } else {
                    let _e523 = x_1;
                    let _e527 = (*maskB)[((_e523 + 1i) & 3i)];
                    local_1 = _e527;
                }
                let _e528 = local_1;
                a1_ = _e528;
                let _e529 = a0_;
                let _e530 = a1_;
                let _e531 = a0_;
                let _e532 = a1_;
                let _e535 = cell[1u];
                let _e538 = cell[2u];
                packedBits = ((vec4<f32>(_e529, _e530, _e531, _e532) * exp2((-(_e535) - (8f * _e538)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e544 = packedBits;
                bits = floor(_e544);
                let _e546 = bits;
                shifted = floor((_e546 * 0.5f));
                let _e549 = bits;
                let _e550 = shifted;
                let _e553 = shifted;
                let _e554 = shifted;
                let _e560 = w[1u];
                vis = mix((_e549 - (_e550 * 2f)), (_e553 - (floor((_e554 * 0.5f)) * 2f)), vec4(_e560));
                let _e563 = vis;
                let _e565 = vis;
                let _e568 = w[0u];
                slices = mix(_e563.xz, _e565.yw, vec2(_e568));
                let _e572 = slices[0u];
                let _e574 = slices[1u];
                let _e576 = w[2u];
                visibility = mix(_e572, _e574, _e576);
                let _e578 = d2_;
                let _e580 = (*lamp)[3u];
                let _e582 = (*lamp)[3u];
                radial = (1f - (_e578 / (_e580 * _e582)));
                let _e586 = direction;
                let _e587 = toLamp;
                let _e589 = d2_;
                mu = (dot(_e586, _e587) / sqrt((_e589 + 64f)));
                let _e593 = mu;
                denom = (1.2025f - (0.9f * _e593));
                let _e596 = denom;
                let _e597 = denom;
                phase = (0.7975f / (_e596 * sqrt(_e597)));
                let _e601 = transmission;
                let _e602 = nextT;
                let _e604 = visibility;
                let _e606 = radial;
                let _e608 = radial;
                let _e610 = phase;
                let _e612 = shaft;
                shaft = (_e612 + (((((_e601 - _e602) * _e604) * _e606) * _e608) * _e610));
            }
            let _e614 = nextT;
            transmission = _e614;
            continue;
        } else {
            break;
        }
        continuing {
            let _e615 = i;
            i = (_e615 + 1i);
        }
    }
    let _e617 = transmission;
    let _e618 = scatter;
    let _e619 = shaft;
    return vec3<f32>(_e617, _e618, _e619);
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
    var sampledColor0_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
    var sampledColor1_: vec4<f32>;
    var param_64: u32;
    var param_65: vec2<f32>;
    var param_66: i32;
    var sampledColor2_: vec4<f32>;
    var param_67: u32;
    var param_68: vec2<f32>;
    var param_69: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_70: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1586_: bool;

    let _e186 = unnamed.fogEyeT[3u];
    if (_e186 > 0f) {
        let _e188 = fog_tex_coord_1;
        let _e190 = unnamed.fogEyeT;
        let _e194 = unnamed.fogEyeT;
        param_52 = _e194.xyz;
        param_53 = (_e188 - _e190.xyz);
        let _e197 = unnamed.fogDistanceVector;
        param_54 = _e197;
        let _e199 = unnamed.fogDepthVector;
        param_55 = _e199;
        let _e202 = unnamed.fogEyeT[3u];
        param_56 = _e202;
        let _e204 = unnamed.fogLamp;
        param_57 = _e204;
        let _e206 = unnamed.fogMaskA;
        param_58 = _e206;
        let _e208 = unnamed.fogMaskB;
        param_59 = _e208;
        let _e209 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59));
        transfer = _e209;
        let _e211 = transfer[0u];
        opacity = (1f - _e211);
        let _e214 = unnamed.fogColor;
        let _e217 = transfer[1u];
        let _e220 = unnamed.fogRgb;
        let _e223 = transfer[2u];
        let _e226 = opacity;
        let _e229 = (((_e214.xyz * _e217) + (_e220.xyz * _e223)) / vec3(max(_e226, 0.000001f)));
        let _e230 = opacity;
        let _e233 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e229.x, _e229.y, _e229.z, (_e230 * _e233));
    } else {
        let _e242 = unnamed.packed_indices[0i][3u];
        let _e248 = unnamed.packed_indices[0i][3u];
        let _e253 = fog_tex_coord_1;
        let _e255 = textureSample(wired_bindless_images[(_e242 & 4095u)], wired_bindless_samplers[((_e248 >> bitcast<u32>(12i)) & 255u)], _e253.xy);
        let _e257 = unnamed.fogColor;
        fog = (_e255 * _e257);
    }
    let _e259 = frag_color0In_1;
    param_60 = _e259.xyz;
    let _e261 = sRGBToLinear_u0028_vf3_u003b((&param_60));
    let _e263 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e261.x, _e261.y, _e261.z, _e263);
    param_61 = 0u;
    let _e268 = frag_tex_coord0_1;
    param_62 = _e268;
    param_63 = 0i;
    let _e269 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor0_ = _e269;
    param_64 = 1u;
    let _e270 = frag_tex_coord1_1;
    param_65 = _e270;
    param_66 = 1i;
    let _e271 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_64), (&param_65), (&param_66));
    sampledColor1_ = _e271;
    param_67 = 2u;
    let _e272 = frag_tex_coord2_1;
    param_68 = _e272;
    param_69 = 2i;
    let _e273 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_67), (&param_68), (&param_69));
    sampledColor2_ = _e273;
    let _e274 = sampledColor0_;
    let _e275 = frag_color0_;
    color0_ = (_e274 * _e275);
    if override_type_3_3 {
        let _e277 = sampledColor1_;
        color1_ = _e277;
        let _e278 = sampledColor2_;
        color2_ = _e278;
        let _e279 = color0_;
        let _e281 = color1_;
        let _e284 = color2_;
        let _e286 = ((_e279.xyz + _e281.xyz) + _e284.xyz);
        let _e288 = color0_[3u];
        let _e290 = color1_[3u];
        let _e293 = color2_[3u];
        base = vec4<f32>(_e286.x, _e286.y, _e286.z, ((_e288 * _e290) * _e293));
    } else {
        if override_type_3_4 {
            let _e299 = sampledColor1_;
            let _e300 = frag_color0_;
            color1_1 = (_e299 * _e300);
            let _e302 = sampledColor2_;
            let _e303 = frag_color0_;
            color2_1 = (_e302 * _e303);
            let _e305 = color0_;
            let _e307 = color1_1;
            let _e310 = color2_1;
            let _e312 = ((_e305.xyz + _e307.xyz) + _e310.xyz);
            let _e314 = color0_[3u];
            let _e316 = color1_1[3u];
            let _e319 = color2_1[3u];
            base = vec4<f32>(_e312.x, _e312.y, _e312.z, ((_e314 * _e316) * _e319));
        } else {
            let _e325 = sampledColor1_;
            color1_2 = _e325;
            let _e326 = sampledColor2_;
            color2_2 = _e326;
            let _e327 = color0_;
            let _e329 = color1_2;
            let _e332 = color2_2;
            let _e334 = ((_e327.xyz * _e329.xyz) * _e332.xyz);
            base[0u] = _e334.x;
            base[1u] = _e334.y;
            base[2u] = _e334.z;
            let _e342 = color0_[3u];
            let _e344 = color1_2[3u];
            let _e347 = color2_2[3u];
            base[3u] = ((_e342 * _e344) * _e347);
        }
    }
    let _e350 = base;
    param_70 = _e350.xyz;
    let _e352 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_70));
    base[0u] = _e352.x;
    base[1u] = _e352.y;
    base[2u] = _e352.z;
    phi_1586_ = override_type_3_5;
    if override_type_3_5 {
        let _e360 = unnamed.worldLightParams;
        phi_1586_ = any((_e360.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e365 = phi_1586_;
    if _e365 {
        let _e368 = unnamed.worldLightParams[1u];
        wetness = clamp(_e368, 0f, 1f);
        let _e372 = unnamed.worldLightParams[2u];
        frost = clamp(_e372, 0f, 1f);
        let _e374 = base;
        luminance = dot(_e374.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e377 = wetness;
        let _e379 = base;
        let _e381 = (_e379.xyz * mix(1f, 0.82f, _e377));
        base[0u] = _e381.x;
        base[1u] = _e381.y;
        base[2u] = _e381.z;
        let _e388 = base;
        let _e390 = luminance;
        let _e392 = luminance;
        let _e394 = luminance;
        let _e396 = frost;
        let _e399 = mix(_e388.xyz, vec3<f32>((_e390 * 0.88f), (_e392 * 0.94f), _e394), vec3((_e396 * 0.55f)));
        base[0u] = _e399.x;
        base[1u] = _e399.y;
        base[2u] = _e399.z;
    }
    let _e408 = unnamed.materialFactors[0u];
    if (_e408 >= 0f) {
        let _e411 = unnamed.materialBaseColor;
        let _e412 = base;
        base = (_e412 * _e411);
    }
    let _e414 = color0_;
    let _e417 = unnamed.emissionRadiance;
    let _e420 = base;
    let _e422 = (_e420.xyz + (_e414.xyz * _e417.xyz));
    base[0u] = _e422.x;
    base[1u] = _e422.y;
    base[2u] = _e422.z;
    let _e429 = wired_advanced_fog_enabled_u0028_();
    if _e429 {
        let _e430 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e430;
        if override_type_3_6 {
            let _e431 = fogAmount;
            let _e433 = base;
            let _e435 = (_e433.xyz * (1f - _e431));
            base[0u] = _e435.x;
            base[1u] = _e435.y;
            base[2u] = _e435.z;
        } else {
            if override_type_3_7 {
                let _e442 = fogAmount;
                let _e444 = base;
                base = (_e444 * (1f - _e442));
            } else {
                if override_type_3_8 {
                    let _e446 = fogAmount;
                    let _e449 = base[3u];
                    base[3u] = (_e449 * (1f - _e446));
                } else {
                    let _e452 = base;
                    let _e455 = unnamed.advancedFogColorDensity;
                    let _e457 = fogAmount;
                    let _e459 = mix(_e452.xyz, _e455.xyz, vec3(_e457));
                    base[0u] = _e459.x;
                    base[1u] = _e459.y;
                    base[2u] = _e459.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e466 = base;
            let _e469 = fog[3u];
            let _e471 = (_e466.xyz * (1f - _e469));
            base[0u] = _e471.x;
            base[1u] = _e471.y;
            base[2u] = _e471.z;
        } else {
            if override_type_3_10 {
                let _e478 = base;
                let _e480 = fog[3u];
                base = (_e478 * (1f - _e480));
            } else {
                if override_type_3_11 {
                    let _e484 = base[3u];
                    let _e486 = fog[3u];
                    base[3u] = (_e484 * (1f - _e486));
                } else {
                    let _e490 = base;
                    let _e491 = fog;
                    let _e493 = fog[3u];
                    base = mix(_e490, _e491, vec4(_e493));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e497 = base[3u];
        if (_e497 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e499 = base;
            let _e501 = base;
            if (dot(_e499.xyz, _e501.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e505 = base;
    out_color = _e505;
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
