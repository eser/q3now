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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e146 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e146 + 0.5f));
    let _e151 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e153 = fogType;
    let _e156 = fogType;
    return (((_e151 > 0.5f) && (_e153 >= 1i)) && (_e156 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e146 = wired_advanced_fog_enabled_u0028_();
    if !(_e146) {
        return 0f;
    }
    let _e149 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e149, 0.000001f));
    let _e154 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e154 + 0.5f));
    let _e157 = fogType_1;
    if (_e157 == 1i) {
        let _e161 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e161 <= 0f) {
            return 0f;
        }
        let _e163 = viewDepth;
        let _e166 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e163 / _e166), 0f, 1f);
    }
    let _e171 = unnamed.advancedFogColorDensity[3u];
    let _e173 = viewDepth;
    opticalDepth = (max(_e171, 0f) * _e173);
    let _e175 = fogType_1;
    if (_e175 == 2i) {
        let _e177 = opticalDepth;
        return clamp((1f - exp(-(_e177))), 0f, 1f);
    }
    let _e182 = opticalDepth;
    let _e183 = opticalDepth;
    return clamp((1f - exp(-((_e182 * _e183)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e150 = (*worldDepth);
    let _e151 = (*receiver);
    let _e152 = (*bias);
    world = select(1f, 0.88f, (_e150 < (_e151 - _e152)));
    let _e156 = world;
    let _e157 = (*shell);
    let _e158 = world;
    filtered = (_e156 + ((_e157 - _e158) * 0.35f));
    let _e162 = (*opaque);
    let _e163 = filtered;
    let _e165 = (*opaque);
    let _e166 = filtered;
    return select(_e166, _e165, (_e162 < _e163));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_368_: bool;

    let _e150 = (*receiver_1);
    let _e151 = (*bias_1);
    z = (_e150 - _e151);
    let _e153 = (*worldDepth_1);
    let _e154 = z;
    world_1 = select(1f, 0.88f, (_e153 < _e154));
    let _e157 = (*modelDepth);
    let _e158 = z;
    let _e159 = (_e157 >= _e158);
    phi_368_ = _e159;
    if !(_e159) {
        let _e161 = (*worldDepth_1);
        let _e162 = (*modelDepth);
        let _e164 = (*worldDepth_1);
        let _e165 = z;
        phi_368_ = ((_e161 > _e162) && (_e164 < _e165));
    }
    let _e169 = phi_368_;
    if _e169 {
        let _e170 = world_1;
        return _e170;
    }
    let _e171 = (*receiver_1);
    let _e172 = (*modelDepth);
    gap = ((_e171 - _e172) * 8192f);
    let _e175 = world_1;
    let _e176 = gap;
    return (_e175 * (0.48f + (0.52f * smoothstep(80f, 112f, _e176))));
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

    let _e179 = (*receiver_2);
    let _e180 = (*bias_2);
    z_1 = (_e179 - _e180);
    let _e182 = (*d00_);
    let _e183 = z_1;
    let _e185 = (*d10_);
    let _e186 = z_1;
    let _e189 = (*d01_);
    let _e190 = z_1;
    let _e193 = (*d11_);
    let _e194 = z_1;
    if ((((_e182 >= _e183) && (_e185 >= _e186)) && (_e189 >= _e190)) && (_e193 >= _e194)) {
        let _e197 = (*worldDepth_2);
        let _e198 = z_1;
        return select(1f, 0.88f, (_e197 < _e198));
    }
    let _e201 = (*worldDepth_2);
    param = _e201;
    let _e202 = (*d00_);
    param_1 = _e202;
    let _e203 = (*receiver_2);
    param_2 = _e203;
    let _e204 = (*bias_2);
    param_3 = _e204;
    let _e205 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e205;
    let _e206 = (*worldDepth_2);
    param_4 = _e206;
    let _e207 = (*d10_);
    param_5 = _e207;
    let _e208 = (*receiver_2);
    param_6 = _e208;
    let _e209 = (*bias_2);
    param_7 = _e209;
    let _e210 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e210;
    let _e211 = (*worldDepth_2);
    param_8 = _e211;
    let _e212 = (*d01_);
    param_9 = _e212;
    let _e213 = (*receiver_2);
    param_10 = _e213;
    let _e214 = (*bias_2);
    param_11 = _e214;
    let _e215 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e215;
    let _e216 = (*worldDepth_2);
    param_12 = _e216;
    let _e217 = (*d11_);
    param_13 = _e217;
    let _e218 = (*receiver_2);
    param_14 = _e218;
    let _e219 = (*bias_2);
    param_15 = _e219;
    let _e220 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e220;
    let _e221 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e221);
    let _e223 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e223);
    let _e225 = a;
    let _e226 = b;
    let _e227 = a;
    let _e229 = (*x);
    row0_ = (_e225 + ((_e226 - _e227) * _e229));
    let _e232 = c;
    let _e233 = d;
    let _e234 = c;
    let _e236 = (*x);
    row1_ = (_e232 + ((_e233 - _e234) * _e236));
    let _e239 = row0_;
    let _e240 = row1_;
    let _e241 = row0_;
    let _e243 = (*y);
    mean = (_e239 + ((_e240 - _e241) * _e243));
    let _e246 = a;
    let _e247 = a;
    let _e249 = b;
    let _e250 = b;
    let _e252 = a;
    let _e253 = a;
    let _e256 = (*x);
    sq0_ = ((_e246 * _e247) + (((_e249 * _e250) - (_e252 * _e253)) * _e256));
    let _e259 = c;
    let _e260 = c;
    let _e262 = d;
    let _e263 = d;
    let _e265 = c;
    let _e266 = c;
    let _e269 = (*x);
    sq1_ = ((_e259 * _e260) + (((_e262 * _e263) - (_e265 * _e266)) * _e269));
    let _e272 = sq0_;
    let _e273 = sq1_;
    let _e274 = sq0_;
    let _e276 = (*y);
    let _e279 = mean;
    let _e280 = mean;
    variance = ((_e272 + ((_e273 - _e274) * _e276)) - (_e279 * _e280));
    let _e283 = mean;
    let _e284 = variance;
    return (_e283 - (1.75f * _e284));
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

    let _e157 = (*q);
    let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
    let _e164 = (*q);
    let _e165 = (_e164 + vec3<i32>(1i, 0i, 0i));
    let _e171 = textureLoad(shadowMap, vec2<i32>(_e165.x, _e165.y), i32(_e165.z), 0i);
    let _e172 = (*q);
    let _e173 = (_e172 + vec3<i32>(0i, 1i, 0i));
    let _e179 = textureLoad(shadowMap, vec2<i32>(_e173.x, _e173.y), i32(_e173.z), 0i);
    let _e180 = (*q);
    let _e181 = (_e180 + vec3<i32>(1i, 1i, 0i));
    let _e187 = textureLoad(shadowMap, vec2<i32>(_e181.x, _e181.y), i32(_e181.z), 0i);
    let _e188 = (*world_2);
    param_16 = _e188;
    param_17 = _e163.x;
    param_18 = _e171.x;
    param_19 = _e179.x;
    param_20 = _e187.x;
    let _e194 = (*f)[0u];
    param_21 = _e194;
    let _e196 = (*f)[1u];
    param_22 = _e196;
    let _e197 = (*z_2);
    param_23 = _e197;
    let _e198 = (*bias_3);
    param_24 = _e198;
    let _e199 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e199;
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
        let _e171 = c_1;
        if (_e171 < 3i) {
            let _e173 = c_1;
            let _e176 = unnamed.cascadeMVP[_e173];
            let _e177 = (*worldPos);
            p = (_e176 * vec4<f32>(_e177.x, _e177.y, _e177.z, 1f)).xyz;
            let _e185 = p[0u];
            let _e188 = p[1u];
            let _e191 = (max(abs(_e185), abs(_e188)) >= 0.99f);
            phi_642_ = _e191;
            if !(_e191) {
                let _e194 = p[2u];
                phi_642_ = (_e194 <= 0f);
            }
            let _e197 = phi_642_;
            phi_649_ = _e197;
            if !(_e197) {
                let _e200 = p[2u];
                phi_649_ = (_e200 >= 1f);
            }
            let _e203 = phi_649_;
            if _e203 {
                continue;
            }
            let _e204 = c_1;
            (*outCascade) = _e204;
            let _e205 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e205).y;
            let _e208 = p;
            let _e212 = edge;
            texel = ((_e208.xy + vec2(1f)) * (0.5f * f32(_e212)));
            let _e216 = texel;
            let _e217 = vec2<i32>(_e216);
            let _e218 = c_1;
            let _e221 = vec3<i32>(_e217.x, _e217.y, _e218);
            let _e227 = textureLoad(shadowMap, vec2<i32>(_e221.x, _e221.y), i32(_e221.z), 0i);
            world_3 = _e227.x;
            let _e229 = texel;
            let _e232 = vec2<i32>((_e229 - vec2(0.5f)));
            let _e233 = c_1;
            let _e237 = edge;
            q_1 = (vec3<i32>(_e232.x, _e232.y, _e233) + vec3<i32>(_e237, 0i, 0i));
            let _e240 = texel;
            f_1 = fract((_e240 - vec2(0.5f)));
            let _e244 = c_1;
            let _e245 = c_1;
            bias_4 = ((1.5f + (f32((_e244 * _e245)) * 2f)) / 8192f);
            let _e251 = q_1;
            param_25 = _e251;
            let _e252 = f_1;
            param_26 = _e252;
            let _e253 = world_3;
            param_27 = _e253;
            let _e255 = p[2u];
            param_28 = _e255;
            let _e256 = bias_4;
            param_29 = _e256;
            let _e257 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e257;
            let _e260 = unnamed.cascadeSplits[3u];
            if (_e260 <= 0f) {
                let _e262 = opaque_1;
                return _e262;
            }
            let _e263 = q_1;
            let _e264 = edge;
            param_30 = (_e263 + vec3<i32>(_e264, 0i, 0i));
            let _e267 = f_1;
            param_31 = _e267;
            let _e268 = world_3;
            param_32 = _e268;
            let _e270 = p[2u];
            param_33 = _e270;
            let _e271 = bias_4;
            param_34 = _e271;
            let _e272 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e272;
            let _e273 = opaque_1;
            param_35 = _e273;
            let _e274 = shell_1;
            param_36 = _e274;
            let _e275 = world_3;
            param_37 = _e275;
            let _e277 = p[2u];
            param_38 = _e277;
            let _e278 = bias_4;
            param_39 = _e278;
            let _e279 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e279;
        } else {
            break;
        }
        continuing {
            let _e280 = c_1;
            c_1 = (_e280 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e149 = (*rgb);
    let _e150 = shadowData_1;
    param_40 = _e150.xyz;
    let _e153 = shadowData_1[3u];
    param_41 = _e153;
    let _e154 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e155 = param_42;
    ignoredCascade = _e155;
    return (_e149 * _e154);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e144 = (*staticLighting);
    return (_e144 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_43 = lightmap_slot;
    let _e149 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e149) {
        let _e151 = (*rgb_1);
        return _e151;
    }
    if override_type_3_ {
        let _e152 = (*rgb_1);
        param_44 = _e152;
        let _e153 = frag_tex_coord0_1;
        param_45 = _e153;
        let _e154 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e154;
    }
    if override_type_3_1 {
        let _e155 = (*rgb_1);
        param_46 = _e155;
        let _e156 = frag_tex_coord1_1;
        param_47 = _e156;
        let _e157 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e157;
    }
    let _e158 = (*rgb_1);
    return _e158;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e146 = (*rgb_2);
    let _e149 = unnamed.worldLightParams[0u];
    boosted = (_e146 * _e149);
    let _e152 = boosted[0u];
    let _e154 = boosted[1u];
    let _e156 = boosted[2u];
    peak = max(_e152, max(_e154, _e156));
    let _e159 = peak;
    if (_e159 > 1f) {
        let _e161 = peak;
        let _e162 = boosted;
        boosted = (_e162 / vec3(_e161));
    }
    let _e165 = boosted;
    return _e165;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e147 = (*c_2);
    (*c_2) = max(_e147, vec3<f32>(0f, 0f, 0f));
    let _e149 = (*c_2);
    cutoff = (_e149 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e151 = (*c_2);
    lo = (_e151 / vec3(12.92f));
    let _e154 = (*c_2);
    hi = pow(((_e154 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e159 = hi;
    let _e160 = lo;
    let _e161 = cutoff;
    return mix(_e159, _e160, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e161));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e149 = (*role);
    let _e151 = (*role);
    let _e156 = unnamed.packed_indices[(_e149 / 4u)][(_e151 % 4u)];
    let _e159 = (*role);
    let _e161 = (*role);
    let _e166 = unnamed.packed_indices[(_e159 / 4u)][(_e161 % 4u)];
    let _e171 = (*uv);
    let _e172 = textureSample(wired_bindless_images[(_e156 & 4095u)], wired_bindless_samplers[((_e166 >> bitcast<u32>(12i)) & 255u)], _e171);
    c_3 = _e172;
    let _e173 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e173))) == 0i) {
        let _e178 = c_3;
        param_48 = _e178.xyz;
        let _e180 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_3[0u] = _e180.x;
        c_3[1u] = _e180.y;
        c_3[2u] = _e180.z;
    }
    let _e187 = (*slot);
    if (lightmap_slot == (_e187 + 1i)) {
        let _e190 = c_3;
        param_49 = _e190.xyz;
        let _e192 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_3[0u] = _e192.x;
        c_3[1u] = _e192.y;
        c_3[2u] = _e192.z;
    }
    let _e199 = c_3;
    return _e199;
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

    let _e211 = (*lower);
    lo_1 = _e211.xyz;
    let _e213 = (*upper);
    hi_1 = _e213.xyz;
    let _e215 = (*ray);
    let _e218 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e215)) / max(abs(_e218), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e222 = lo_1;
    let _e223 = (*eye);
    let _e225 = inv;
    a_1 = ((_e222 - _e223) * _e225);
    let _e227 = hi_1;
    let _e228 = (*eye);
    let _e230 = inv;
    b_1 = ((_e227 - _e228) * _e230);
    let _e232 = a_1;
    let _e233 = b_1;
    nearT = min(_e232, _e233);
    let _e235 = a_1;
    let _e236 = b_1;
    farT = max(_e235, _e236);
    let _e239 = nearT[0u];
    let _e241 = nearT[1u];
    let _e243 = nearT[2u];
    enter = max(0f, max(_e239, max(_e241, _e243)));
    let _e248 = farT[0u];
    let _e250 = farT[1u];
    let _e252 = farT[2u];
    leave = min(1f, min(_e248, min(_e250, _e252)));
    let _e256 = leave;
    let _e257 = enter;
    if (_e256 <= _e257) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e260 = (*lower)[3u];
    let _e262 = scale;
    p_1 = floor((vec4(_e260) / _e262));
    let _e266 = (*upper)[3u];
    let _e268 = scale;
    q_2 = floor((vec4(_e266) / _e268));
    let _e271 = p_1;
    let _e272 = p_1;
    p_1 = ((_e271 - (floor((_e272 / vec4(64f))) * 64f)) / vec4(63f));
    let _e280 = q_2;
    let _e281 = q_2;
    q_2 = ((_e280 - (floor((_e281 / vec4(64f))) * 64f)) / vec4(63f));
    let _e289 = hi_1;
    let _e290 = lo_1;
    extent = ((_e289 - _e290) + vec3<f32>(0f, 0f, 128f));
    let _e293 = lo_1;
    let _e294 = p_1;
    let _e296 = extent;
    lightA = (_e293 + (_e294.xyz * _e296));
    let _e299 = lo_1;
    let _e300 = q_2;
    let _e302 = extent;
    lightB = (_e299 + (_e300.xyz * _e302));
    let _e306 = hi_1[2u];
    let _e308 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e306 - _e308) * 0.4f)));
    let _e313 = (*ray);
    distanceToSurface = max(length(_e313), 0.0001f);
    let _e316 = (*ray);
    let _e317 = distanceToSurface;
    direction = (_e316 / vec3(_e317));
    let _e320 = leave;
    let _e321 = enter;
    strideT = ((_e320 - _e321) * 0.25f);
    let _e324 = distanceToSurface;
    let _e325 = strideT;
    let _e327 = (*extinction);
    stepStops = ((_e324 * _e325) * _e327);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e329 = lo_1;
    let _e330 = (*lamp);
    let _e333 = (*lamp)[3u];
    gridLo = max(_e329, (_e330.xyz - vec3(_e333)));
    let _e337 = hi_1;
    let _e338 = (*lamp);
    let _e341 = (*lamp)[3u];
    gridHi = min(_e337, (_e338.xyz + vec3(_e341)));
    let _e345 = gridHi;
    let _e346 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e345 - _e346), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e350 = i;
        if (_e350 < 4i) {
            let _e352 = (*eye);
            let _e353 = (*ray);
            let _e354 = enter;
            let _e355 = i;
            let _e358 = strideT;
            pos = (_e352 + (_e353 * (_e354 + ((f32(_e355) + 0.5f) * _e358))));
            let _e364 = hi_1[2u];
            let _e366 = pos[2u];
            height = max((_e364 - _e366), 0f);
            let _e369 = pos;
            fold = sin(dot(_e369, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e372 = fold;
            let _e373 = pos;
            let _e375 = fold;
            strata = (_e372 * sin((dot(_e373, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e375)));
            let _e379 = height;
            let _e380 = strata;
            layer = max(0f, (_e379 * (1f + (0.32f * _e380))));
            let _e385 = edge_1;
            let _e386 = layer;
            let _e388 = height;
            let _e394 = strata;
            density = ((smoothstep(0f, _e385, _e386) * (0.78f + (0.42f * min((_e388 / 64f), 1f)))) * (1f + (0.22f * _e394)));
            let _e398 = transmission;
            let _e399 = stepStops;
            let _e401 = density;
            nextT = (_e398 * exp2((-(_e399) * _e401)));
            let _e405 = lightA;
            let _e406 = pos;
            da = (_e405 - _e406);
            let _e408 = lightB;
            let _e409 = pos;
            db = (_e408 - _e409);
            let _e411 = da;
            let _e412 = da;
            fallA = (16384f / (16384f + dot(_e411, _e412)));
            let _e416 = db;
            let _e417 = db;
            fallB = (16384f / (16384f + dot(_e416, _e417)));
            let _e422 = p_1[3u];
            let _e423 = fallA;
            let _e425 = direction;
            let _e426 = da;
            let _e429 = fallA;
            let _e436 = q_2[3u];
            let _e437 = fallB;
            let _e439 = direction;
            let _e440 = db;
            let _e443 = fallB;
            direct = (((_e422 * _e423) * (1f + (((0.65f * dot(_e425, _e426)) * sqrt(_e429)) / 128f))) + ((_e436 * _e437) * (1f + (((0.65f * dot(_e439, _e440)) * sqrt(_e443)) / 128f))));
            let _e451 = p_1[3u];
            let _e453 = q_2[3u];
            let _e457 = direct;
            source = ((1f - (0.12f * max(_e451, _e453))) + (1.1f * _e457));
            let _e460 = transmission;
            let _e461 = nextT;
            let _e463 = source;
            let _e465 = scatter;
            scatter = (_e465 + ((_e460 - _e461) * _e463));
            let _e467 = (*lamp);
            let _e469 = pos;
            toLamp = (_e467.xyz - _e469);
            let _e471 = toLamp;
            let _e472 = toLamp;
            d2_ = dot(_e471, _e472);
            let _e475 = (*lamp)[3u];
            let _e476 = (_e475 > 0f);
            phi_1169_ = _e476;
            if _e476 {
                let _e477 = d2_;
                let _e479 = (*lamp)[3u];
                let _e481 = (*lamp)[3u];
                phi_1169_ = (_e477 < (_e479 * _e481));
            }
            let _e485 = phi_1169_;
            if _e485 {
                let _e486 = pos;
                let _e487 = gridLo;
                let _e489 = gridScale;
                uv_1 = clamp((((_e486 - _e487) * _e489) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e493 = uv_1;
                cell = min(floor(_e493), vec3<f32>(6f, 6f, 1f));
                let _e496 = uv_1;
                let _e497 = cell;
                w = (_e496 - _e497);
                let _e500 = cell[0u];
                x_1 = i32(_e500);
                let _e502 = x_1;
                if (_e502 < 4i) {
                    let _e504 = x_1;
                    let _e507 = (*maskA)[(_e504 & 3i)];
                    local = _e507;
                } else {
                    let _e508 = x_1;
                    let _e511 = (*maskB)[(_e508 & 3i)];
                    local = _e511;
                }
                let _e512 = local;
                a0_ = _e512;
                let _e513 = x_1;
                if (_e513 < 3i) {
                    let _e515 = x_1;
                    let _e519 = (*maskA)[((_e515 + 1i) & 3i)];
                    local_1 = _e519;
                } else {
                    let _e520 = x_1;
                    let _e524 = (*maskB)[((_e520 + 1i) & 3i)];
                    local_1 = _e524;
                }
                let _e525 = local_1;
                a1_ = _e525;
                let _e526 = a0_;
                let _e527 = a1_;
                let _e528 = a0_;
                let _e529 = a1_;
                let _e532 = cell[1u];
                let _e535 = cell[2u];
                packedBits = ((vec4<f32>(_e526, _e527, _e528, _e529) * exp2((-(_e532) - (8f * _e535)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e541 = packedBits;
                bits = floor(_e541);
                let _e543 = bits;
                shifted = floor((_e543 * 0.5f));
                let _e546 = bits;
                let _e547 = shifted;
                let _e550 = shifted;
                let _e551 = shifted;
                let _e557 = w[1u];
                vis = mix((_e546 - (_e547 * 2f)), (_e550 - (floor((_e551 * 0.5f)) * 2f)), vec4(_e557));
                let _e560 = vis;
                let _e562 = vis;
                let _e565 = w[0u];
                slices = mix(_e560.xz, _e562.yw, vec2(_e565));
                let _e569 = slices[0u];
                let _e571 = slices[1u];
                let _e573 = w[2u];
                visibility = mix(_e569, _e571, _e573);
                let _e575 = d2_;
                let _e577 = (*lamp)[3u];
                let _e579 = (*lamp)[3u];
                radial = (1f - (_e575 / (_e577 * _e579)));
                let _e583 = direction;
                let _e584 = toLamp;
                let _e586 = d2_;
                mu = (dot(_e583, _e584) / sqrt((_e586 + 64f)));
                let _e590 = mu;
                denom = (1.2025f - (0.9f * _e590));
                let _e593 = denom;
                let _e594 = denom;
                phase = (0.7975f / (_e593 * sqrt(_e594)));
                let _e598 = transmission;
                let _e599 = nextT;
                let _e601 = visibility;
                let _e603 = radial;
                let _e605 = radial;
                let _e607 = phase;
                let _e609 = shaft;
                shaft = (_e609 + (((((_e598 - _e599) * _e601) * _e603) * _e605) * _e607));
            }
            let _e611 = nextT;
            transmission = _e611;
            continue;
        } else {
            break;
        }
        continuing {
            let _e612 = i;
            i = (_e612 + 1i);
        }
    }
    let _e614 = transmission;
    let _e615 = scatter;
    let _e616 = shaft;
    return vec3<f32>(_e614, _e615, _e616);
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
    var phi_1528_: bool;

    let _e174 = unnamed.fogEyeT[3u];
    if (_e174 > 0f) {
        let _e176 = fog_tex_coord_1;
        let _e178 = unnamed.fogEyeT;
        let _e182 = unnamed.fogEyeT;
        param_50 = _e182.xyz;
        param_51 = (_e176 - _e178.xyz);
        let _e185 = unnamed.fogDistanceVector;
        param_52 = _e185;
        let _e187 = unnamed.fogDepthVector;
        param_53 = _e187;
        let _e190 = unnamed.fogEyeT[3u];
        param_54 = _e190;
        let _e192 = unnamed.fogLamp;
        param_55 = _e192;
        let _e194 = unnamed.fogMaskA;
        param_56 = _e194;
        let _e196 = unnamed.fogMaskB;
        param_57 = _e196;
        let _e197 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57));
        transfer = _e197;
        let _e199 = transfer[0u];
        opacity = (1f - _e199);
        let _e202 = unnamed.fogColor;
        let _e205 = transfer[1u];
        let _e208 = unnamed.fogRgb;
        let _e211 = transfer[2u];
        let _e214 = opacity;
        let _e217 = (((_e202.xyz * _e205) + (_e208.xyz * _e211)) / vec3(max(_e214, 0.000001f)));
        let _e218 = opacity;
        let _e221 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e217.x, _e217.y, _e217.z, (_e218 * _e221));
    } else {
        let _e230 = unnamed.packed_indices[0i][3u];
        let _e236 = unnamed.packed_indices[0i][3u];
        let _e241 = fog_tex_coord_1;
        let _e243 = textureSample(wired_bindless_images[(_e230 & 4095u)], wired_bindless_samplers[((_e236 >> bitcast<u32>(12i)) & 255u)], _e241.xy);
        let _e245 = unnamed.fogColor;
        fog = (_e243 * _e245);
    }
    param_58 = 0u;
    let _e247 = frag_tex_coord0_1;
    param_59 = _e247;
    param_60 = 0i;
    let _e248 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor0_ = _e248;
    param_61 = 1u;
    let _e249 = frag_tex_coord1_1;
    param_62 = _e249;
    param_63 = 1i;
    let _e250 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor1_ = _e250;
    let _e251 = sampledColor0_;
    color0_ = _e251;
    if override_type_3_2 {
        let _e252 = sampledColor1_;
        color1_ = _e252;
        let _e253 = color0_;
        let _e255 = color1_;
        let _e257 = (_e253.xyz + _e255.xyz);
        let _e259 = color0_[3u];
        let _e261 = color1_[3u];
        base = vec4<f32>(_e257.x, _e257.y, _e257.z, (_e259 * _e261));
    } else {
        if override_type_3_3 {
            let _e267 = sampledColor1_;
            color1_1 = _e267;
            let _e268 = color0_;
            let _e270 = color1_1;
            let _e272 = (_e268.xyz + _e270.xyz);
            let _e274 = color0_[3u];
            let _e276 = color1_1[3u];
            base = vec4<f32>(_e272.x, _e272.y, _e272.z, (_e274 * _e276));
        } else {
            let _e282 = sampledColor1_;
            color1_2 = _e282;
            let _e283 = color0_;
            let _e285 = color1_2;
            let _e287 = (_e283.xyz * _e285.xyz);
            base[0u] = _e287.x;
            base[1u] = _e287.y;
            base[2u] = _e287.z;
            let _e295 = color0_[3u];
            let _e297 = color1_2[3u];
            base[3u] = (_e295 * _e297);
        }
    }
    let _e300 = base;
    param_64 = _e300.xyz;
    let _e302 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_64));
    base[0u] = _e302.x;
    base[1u] = _e302.y;
    base[2u] = _e302.z;
    phi_1528_ = override_type_3_4;
    if override_type_3_4 {
        let _e310 = unnamed.worldLightParams;
        phi_1528_ = any((_e310.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e315 = phi_1528_;
    if _e315 {
        let _e318 = unnamed.worldLightParams[1u];
        wetness = clamp(_e318, 0f, 1f);
        let _e322 = unnamed.worldLightParams[2u];
        frost = clamp(_e322, 0f, 1f);
        let _e324 = base;
        luminance = dot(_e324.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e327 = wetness;
        let _e329 = base;
        let _e331 = (_e329.xyz * mix(1f, 0.82f, _e327));
        base[0u] = _e331.x;
        base[1u] = _e331.y;
        base[2u] = _e331.z;
        let _e338 = base;
        let _e340 = luminance;
        let _e342 = luminance;
        let _e344 = luminance;
        let _e346 = frost;
        let _e349 = mix(_e338.xyz, vec3<f32>((_e340 * 0.88f), (_e342 * 0.94f), _e344), vec3((_e346 * 0.55f)));
        base[0u] = _e349.x;
        base[1u] = _e349.y;
        base[2u] = _e349.z;
    }
    let _e358 = unnamed.materialFactors[0u];
    if (_e358 >= 0f) {
        let _e361 = unnamed.materialBaseColor;
        let _e362 = base;
        base = (_e362 * _e361);
    }
    let _e364 = color0_;
    let _e367 = unnamed.emissionRadiance;
    let _e370 = base;
    let _e372 = (_e370.xyz + (_e364.xyz * _e367.xyz));
    base[0u] = _e372.x;
    base[1u] = _e372.y;
    base[2u] = _e372.z;
    let _e379 = wired_advanced_fog_enabled_u0028_();
    if _e379 {
        let _e380 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e380;
        if override_type_3_5 {
            let _e381 = fogAmount;
            let _e383 = base;
            let _e385 = (_e383.xyz * (1f - _e381));
            base[0u] = _e385.x;
            base[1u] = _e385.y;
            base[2u] = _e385.z;
        } else {
            if override_type_3_6 {
                let _e392 = fogAmount;
                let _e394 = base;
                base = (_e394 * (1f - _e392));
            } else {
                if override_type_3_7 {
                    let _e396 = fogAmount;
                    let _e399 = base[3u];
                    base[3u] = (_e399 * (1f - _e396));
                } else {
                    let _e402 = base;
                    let _e405 = unnamed.advancedFogColorDensity;
                    let _e407 = fogAmount;
                    let _e409 = mix(_e402.xyz, _e405.xyz, vec3(_e407));
                    base[0u] = _e409.x;
                    base[1u] = _e409.y;
                    base[2u] = _e409.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e416 = base;
            let _e419 = fog[3u];
            let _e421 = (_e416.xyz * (1f - _e419));
            base[0u] = _e421.x;
            base[1u] = _e421.y;
            base[2u] = _e421.z;
        } else {
            if override_type_3_9 {
                let _e428 = base;
                let _e430 = fog[3u];
                base = (_e428 * (1f - _e430));
            } else {
                if override_type_3_10 {
                    let _e434 = base[3u];
                    let _e436 = fog[3u];
                    base[3u] = (_e434 * (1f - _e436));
                } else {
                    let _e440 = base;
                    let _e441 = fog;
                    let _e443 = fog[3u];
                    base = mix(_e440, _e441, vec4(_e443));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e447 = base[3u];
        if (_e447 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e449 = base;
            let _e451 = base;
            if (dot(_e449.xyz, _e451.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e455 = base;
    out_color = _e455;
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
