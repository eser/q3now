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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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

    let _e143 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e143 + 0.5f));
    let _e148 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e150 = fogType;
    let _e153 = fogType;
    return (((_e148 > 0.5f) && (_e150 >= 1i)) && (_e153 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e143 = wired_advanced_fog_enabled_u0028_();
    if !(_e143) {
        return 0f;
    }
    let _e146 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e146, 0.000001f));
    let _e151 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e151 + 0.5f));
    let _e154 = fogType_1;
    if (_e154 == 1i) {
        let _e158 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e158 <= 0f) {
            return 0f;
        }
        let _e160 = viewDepth;
        let _e163 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e160 / _e163), 0f, 1f);
    }
    let _e168 = unnamed.advancedFogColorDensity[3u];
    let _e170 = viewDepth;
    opticalDepth = (max(_e168, 0f) * _e170);
    let _e172 = fogType_1;
    if (_e172 == 2i) {
        let _e174 = opticalDepth;
        return clamp((1f - exp(-(_e174))), 0f, 1f);
    }
    let _e179 = opticalDepth;
    let _e180 = opticalDepth;
    return clamp((1f - exp(-((_e179 * _e180)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e147 = (*worldDepth);
    let _e148 = (*receiver);
    let _e149 = (*bias);
    world = select(1f, 0.88f, (_e147 < (_e148 - _e149)));
    let _e153 = world;
    let _e154 = (*shell);
    let _e155 = world;
    filtered = (_e153 + ((_e154 - _e155) * 0.35f));
    let _e159 = (*opaque);
    let _e160 = filtered;
    let _e162 = (*opaque);
    let _e163 = filtered;
    return select(_e163, _e162, (_e159 < _e160));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_368_: bool;

    let _e147 = (*receiver_1);
    let _e148 = (*bias_1);
    z = (_e147 - _e148);
    let _e150 = (*worldDepth_1);
    let _e151 = z;
    world_1 = select(1f, 0.88f, (_e150 < _e151));
    let _e154 = (*modelDepth);
    let _e155 = z;
    let _e156 = (_e154 >= _e155);
    phi_368_ = _e156;
    if !(_e156) {
        let _e158 = (*worldDepth_1);
        let _e159 = (*modelDepth);
        let _e161 = (*worldDepth_1);
        let _e162 = z;
        phi_368_ = ((_e158 > _e159) && (_e161 < _e162));
    }
    let _e166 = phi_368_;
    if _e166 {
        let _e167 = world_1;
        return _e167;
    }
    let _e168 = (*receiver_1);
    let _e169 = (*modelDepth);
    gap = ((_e168 - _e169) * 8192f);
    let _e172 = world_1;
    let _e173 = gap;
    return (_e172 * (0.48f + (0.52f * smoothstep(80f, 112f, _e173))));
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

    let _e176 = (*receiver_2);
    let _e177 = (*bias_2);
    z_1 = (_e176 - _e177);
    let _e179 = (*d00_);
    let _e180 = z_1;
    let _e182 = (*d10_);
    let _e183 = z_1;
    let _e186 = (*d01_);
    let _e187 = z_1;
    let _e190 = (*d11_);
    let _e191 = z_1;
    if ((((_e179 >= _e180) && (_e182 >= _e183)) && (_e186 >= _e187)) && (_e190 >= _e191)) {
        let _e194 = (*worldDepth_2);
        let _e195 = z_1;
        return select(1f, 0.88f, (_e194 < _e195));
    }
    let _e198 = (*worldDepth_2);
    param = _e198;
    let _e199 = (*d00_);
    param_1 = _e199;
    let _e200 = (*receiver_2);
    param_2 = _e200;
    let _e201 = (*bias_2);
    param_3 = _e201;
    let _e202 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e202;
    let _e203 = (*worldDepth_2);
    param_4 = _e203;
    let _e204 = (*d10_);
    param_5 = _e204;
    let _e205 = (*receiver_2);
    param_6 = _e205;
    let _e206 = (*bias_2);
    param_7 = _e206;
    let _e207 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e207;
    let _e208 = (*worldDepth_2);
    param_8 = _e208;
    let _e209 = (*d01_);
    param_9 = _e209;
    let _e210 = (*receiver_2);
    param_10 = _e210;
    let _e211 = (*bias_2);
    param_11 = _e211;
    let _e212 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e212;
    let _e213 = (*worldDepth_2);
    param_12 = _e213;
    let _e214 = (*d11_);
    param_13 = _e214;
    let _e215 = (*receiver_2);
    param_14 = _e215;
    let _e216 = (*bias_2);
    param_15 = _e216;
    let _e217 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e217;
    let _e218 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e218);
    let _e220 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e220);
    let _e222 = a;
    let _e223 = b;
    let _e224 = a;
    let _e226 = (*x);
    row0_ = (_e222 + ((_e223 - _e224) * _e226));
    let _e229 = c;
    let _e230 = d;
    let _e231 = c;
    let _e233 = (*x);
    row1_ = (_e229 + ((_e230 - _e231) * _e233));
    let _e236 = row0_;
    let _e237 = row1_;
    let _e238 = row0_;
    let _e240 = (*y);
    mean = (_e236 + ((_e237 - _e238) * _e240));
    let _e243 = a;
    let _e244 = a;
    let _e246 = b;
    let _e247 = b;
    let _e249 = a;
    let _e250 = a;
    let _e253 = (*x);
    sq0_ = ((_e243 * _e244) + (((_e246 * _e247) - (_e249 * _e250)) * _e253));
    let _e256 = c;
    let _e257 = c;
    let _e259 = d;
    let _e260 = d;
    let _e262 = c;
    let _e263 = c;
    let _e266 = (*x);
    sq1_ = ((_e256 * _e257) + (((_e259 * _e260) - (_e262 * _e263)) * _e266));
    let _e269 = sq0_;
    let _e270 = sq1_;
    let _e271 = sq0_;
    let _e273 = (*y);
    let _e276 = mean;
    let _e277 = mean;
    variance = ((_e269 + ((_e270 - _e271) * _e273)) - (_e276 * _e277));
    let _e280 = mean;
    let _e281 = variance;
    return (_e280 - (1.75f * _e281));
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

    let _e154 = (*q);
    let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
    let _e161 = (*q);
    let _e162 = (_e161 + vec3<i32>(1i, 0i, 0i));
    let _e168 = textureLoad(shadowMap, vec2<i32>(_e162.x, _e162.y), i32(_e162.z), 0i);
    let _e169 = (*q);
    let _e170 = (_e169 + vec3<i32>(0i, 1i, 0i));
    let _e176 = textureLoad(shadowMap, vec2<i32>(_e170.x, _e170.y), i32(_e170.z), 0i);
    let _e177 = (*q);
    let _e178 = (_e177 + vec3<i32>(1i, 1i, 0i));
    let _e184 = textureLoad(shadowMap, vec2<i32>(_e178.x, _e178.y), i32(_e178.z), 0i);
    let _e185 = (*world_2);
    param_16 = _e185;
    param_17 = _e160.x;
    param_18 = _e168.x;
    param_19 = _e176.x;
    param_20 = _e184.x;
    let _e191 = (*f)[0u];
    param_21 = _e191;
    let _e193 = (*f)[1u];
    param_22 = _e193;
    let _e194 = (*z_2);
    param_23 = _e194;
    let _e195 = (*bias_3);
    param_24 = _e195;
    let _e196 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e196;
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
        let _e168 = c_1;
        if (_e168 < 3i) {
            let _e170 = c_1;
            let _e173 = unnamed.cascadeMVP[_e170];
            let _e174 = (*worldPos);
            p = (_e173 * vec4<f32>(_e174.x, _e174.y, _e174.z, 1f)).xyz;
            let _e182 = p[0u];
            let _e185 = p[1u];
            let _e188 = (max(abs(_e182), abs(_e185)) >= 0.99f);
            phi_642_ = _e188;
            if !(_e188) {
                let _e191 = p[2u];
                phi_642_ = (_e191 <= 0f);
            }
            let _e194 = phi_642_;
            phi_649_ = _e194;
            if !(_e194) {
                let _e197 = p[2u];
                phi_649_ = (_e197 >= 1f);
            }
            let _e200 = phi_649_;
            if _e200 {
                continue;
            }
            let _e201 = c_1;
            (*outCascade) = _e201;
            let _e202 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e202).y;
            let _e205 = p;
            let _e209 = edge;
            texel = ((_e205.xy + vec2(1f)) * (0.5f * f32(_e209)));
            let _e213 = texel;
            let _e214 = vec2<i32>(_e213);
            let _e215 = c_1;
            let _e218 = vec3<i32>(_e214.x, _e214.y, _e215);
            let _e224 = textureLoad(shadowMap, vec2<i32>(_e218.x, _e218.y), i32(_e218.z), 0i);
            world_3 = _e224.x;
            let _e226 = texel;
            let _e229 = vec2<i32>((_e226 - vec2(0.5f)));
            let _e230 = c_1;
            let _e234 = edge;
            q_1 = (vec3<i32>(_e229.x, _e229.y, _e230) + vec3<i32>(_e234, 0i, 0i));
            let _e237 = texel;
            f_1 = fract((_e237 - vec2(0.5f)));
            let _e241 = c_1;
            let _e242 = c_1;
            bias_4 = ((1.5f + (f32((_e241 * _e242)) * 2f)) / 8192f);
            let _e248 = q_1;
            param_25 = _e248;
            let _e249 = f_1;
            param_26 = _e249;
            let _e250 = world_3;
            param_27 = _e250;
            let _e252 = p[2u];
            param_28 = _e252;
            let _e253 = bias_4;
            param_29 = _e253;
            let _e254 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e254;
            let _e257 = unnamed.cascadeSplits[3u];
            if (_e257 <= 0f) {
                let _e259 = opaque_1;
                return _e259;
            }
            let _e260 = q_1;
            let _e261 = edge;
            param_30 = (_e260 + vec3<i32>(_e261, 0i, 0i));
            let _e264 = f_1;
            param_31 = _e264;
            let _e265 = world_3;
            param_32 = _e265;
            let _e267 = p[2u];
            param_33 = _e267;
            let _e268 = bias_4;
            param_34 = _e268;
            let _e269 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e269;
            let _e270 = opaque_1;
            param_35 = _e270;
            let _e271 = shell_1;
            param_36 = _e271;
            let _e272 = world_3;
            param_37 = _e272;
            let _e274 = p[2u];
            param_38 = _e274;
            let _e275 = bias_4;
            param_39 = _e275;
            let _e276 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e276;
        } else {
            break;
        }
        continuing {
            let _e277 = c_1;
            c_1 = (_e277 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_40: vec3<f32>;
    var param_41: f32;
    var param_42: i32;

    let _e146 = (*rgb);
    let _e147 = shadowData_1;
    param_40 = _e147.xyz;
    let _e150 = shadowData_1[3u];
    param_41 = _e150;
    let _e151 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_40), (&param_41), (&param_42));
    let _e152 = param_42;
    ignoredCascade = _e152;
    return (_e146 * _e151);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e141 = (*staticLighting);
    return (_e141 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_43: i32;
    var param_44: vec3<f32>;
    var param_45: vec2<f32>;

    param_43 = lightmap_slot;
    let _e144 = wired_csm_receiver_u0028_i1_u003b((&param_43));
    if !(_e144) {
        let _e146 = (*rgb_1);
        return _e146;
    }
    if override_type_3_ {
        let _e147 = (*rgb_1);
        param_44 = _e147;
        let _e148 = frag_tex_coord0_1;
        param_45 = _e148;
        let _e149 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_44), (&param_45));
        return _e149;
    }
    let _e150 = (*rgb_1);
    return _e150;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e143 = (*rgb_2);
    let _e146 = unnamed.worldLightParams[0u];
    boosted = (_e143 * _e146);
    let _e149 = boosted[0u];
    let _e151 = boosted[1u];
    let _e153 = boosted[2u];
    peak = max(_e149, max(_e151, _e153));
    let _e156 = peak;
    if (_e156 > 1f) {
        let _e158 = peak;
        let _e159 = boosted;
        boosted = (_e159 / vec3(_e158));
    }
    let _e162 = boosted;
    return _e162;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e144 = (*c_2);
    (*c_2) = max(_e144, vec3<f32>(0f, 0f, 0f));
    let _e146 = (*c_2);
    cutoff = (_e146 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e148 = (*c_2);
    lo = (_e148 / vec3(12.92f));
    let _e151 = (*c_2);
    hi = pow(((_e151 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e156 = hi;
    let _e157 = lo;
    let _e158 = cutoff;
    return mix(_e156, _e157, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e158));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_46: vec3<f32>;
    var param_47: vec3<f32>;

    let _e146 = (*role);
    let _e148 = (*role);
    let _e153 = unnamed.packed_indices[(_e146 / 4u)][(_e148 % 4u)];
    let _e156 = (*role);
    let _e158 = (*role);
    let _e163 = unnamed.packed_indices[(_e156 / 4u)][(_e158 % 4u)];
    let _e168 = (*uv);
    let _e169 = textureSample(wired_bindless_images[(_e153 & 4095u)], wired_bindless_samplers[((_e163 >> bitcast<u32>(12i)) & 255u)], _e168);
    c_3 = _e169;
    let _e170 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e170))) == 0i) {
        let _e175 = c_3;
        param_46 = _e175.xyz;
        let _e177 = sRGBToLinear_u0028_vf3_u003b((&param_46));
        c_3[0u] = _e177.x;
        c_3[1u] = _e177.y;
        c_3[2u] = _e177.z;
    }
    let _e184 = (*slot);
    if (lightmap_slot == (_e184 + 1i)) {
        let _e187 = c_3;
        param_47 = _e187.xyz;
        let _e189 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_47));
        c_3[0u] = _e189.x;
        c_3[1u] = _e189.y;
        c_3[2u] = _e189.z;
    }
    let _e196 = c_3;
    return _e196;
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

    let _e208 = (*lower);
    lo_1 = _e208.xyz;
    let _e210 = (*upper);
    hi_1 = _e210.xyz;
    let _e212 = (*ray);
    let _e215 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e212)) / max(abs(_e215), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e219 = lo_1;
    let _e220 = (*eye);
    let _e222 = inv;
    a_1 = ((_e219 - _e220) * _e222);
    let _e224 = hi_1;
    let _e225 = (*eye);
    let _e227 = inv;
    b_1 = ((_e224 - _e225) * _e227);
    let _e229 = a_1;
    let _e230 = b_1;
    nearT = min(_e229, _e230);
    let _e232 = a_1;
    let _e233 = b_1;
    farT = max(_e232, _e233);
    let _e236 = nearT[0u];
    let _e238 = nearT[1u];
    let _e240 = nearT[2u];
    enter = max(0f, max(_e236, max(_e238, _e240)));
    let _e245 = farT[0u];
    let _e247 = farT[1u];
    let _e249 = farT[2u];
    leave = min(1f, min(_e245, min(_e247, _e249)));
    let _e253 = leave;
    let _e254 = enter;
    if (_e253 <= _e254) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e257 = (*lower)[3u];
    let _e259 = scale;
    p_1 = floor((vec4(_e257) / _e259));
    let _e263 = (*upper)[3u];
    let _e265 = scale;
    q_2 = floor((vec4(_e263) / _e265));
    let _e268 = p_1;
    let _e269 = p_1;
    p_1 = ((_e268 - (floor((_e269 / vec4(64f))) * 64f)) / vec4(63f));
    let _e277 = q_2;
    let _e278 = q_2;
    q_2 = ((_e277 - (floor((_e278 / vec4(64f))) * 64f)) / vec4(63f));
    let _e286 = hi_1;
    let _e287 = lo_1;
    extent = ((_e286 - _e287) + vec3<f32>(0f, 0f, 128f));
    let _e290 = lo_1;
    let _e291 = p_1;
    let _e293 = extent;
    lightA = (_e290 + (_e291.xyz * _e293));
    let _e296 = lo_1;
    let _e297 = q_2;
    let _e299 = extent;
    lightB = (_e296 + (_e297.xyz * _e299));
    let _e303 = hi_1[2u];
    let _e305 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e303 - _e305) * 0.4f)));
    let _e310 = (*ray);
    distanceToSurface = max(length(_e310), 0.0001f);
    let _e313 = (*ray);
    let _e314 = distanceToSurface;
    direction = (_e313 / vec3(_e314));
    let _e317 = leave;
    let _e318 = enter;
    strideT = ((_e317 - _e318) * 0.25f);
    let _e321 = distanceToSurface;
    let _e322 = strideT;
    let _e324 = (*extinction);
    stepStops = ((_e321 * _e322) * _e324);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e326 = lo_1;
    let _e327 = (*lamp);
    let _e330 = (*lamp)[3u];
    gridLo = max(_e326, (_e327.xyz - vec3(_e330)));
    let _e334 = hi_1;
    let _e335 = (*lamp);
    let _e338 = (*lamp)[3u];
    gridHi = min(_e334, (_e335.xyz + vec3(_e338)));
    let _e342 = gridHi;
    let _e343 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e342 - _e343), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e347 = i;
        if (_e347 < 4i) {
            let _e349 = (*eye);
            let _e350 = (*ray);
            let _e351 = enter;
            let _e352 = i;
            let _e355 = strideT;
            pos = (_e349 + (_e350 * (_e351 + ((f32(_e352) + 0.5f) * _e355))));
            let _e361 = hi_1[2u];
            let _e363 = pos[2u];
            height = max((_e361 - _e363), 0f);
            let _e366 = pos;
            fold = sin(dot(_e366, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e369 = fold;
            let _e370 = pos;
            let _e372 = fold;
            strata = (_e369 * sin((dot(_e370, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e372)));
            let _e376 = height;
            let _e377 = strata;
            layer = max(0f, (_e376 * (1f + (0.32f * _e377))));
            let _e382 = edge_1;
            let _e383 = layer;
            let _e385 = height;
            let _e391 = strata;
            density = ((smoothstep(0f, _e382, _e383) * (0.78f + (0.42f * min((_e385 / 64f), 1f)))) * (1f + (0.22f * _e391)));
            let _e395 = transmission;
            let _e396 = stepStops;
            let _e398 = density;
            nextT = (_e395 * exp2((-(_e396) * _e398)));
            let _e402 = lightA;
            let _e403 = pos;
            da = (_e402 - _e403);
            let _e405 = lightB;
            let _e406 = pos;
            db = (_e405 - _e406);
            let _e408 = da;
            let _e409 = da;
            fallA = (16384f / (16384f + dot(_e408, _e409)));
            let _e413 = db;
            let _e414 = db;
            fallB = (16384f / (16384f + dot(_e413, _e414)));
            let _e419 = p_1[3u];
            let _e420 = fallA;
            let _e422 = direction;
            let _e423 = da;
            let _e426 = fallA;
            let _e433 = q_2[3u];
            let _e434 = fallB;
            let _e436 = direction;
            let _e437 = db;
            let _e440 = fallB;
            direct = (((_e419 * _e420) * (1f + (((0.65f * dot(_e422, _e423)) * sqrt(_e426)) / 128f))) + ((_e433 * _e434) * (1f + (((0.65f * dot(_e436, _e437)) * sqrt(_e440)) / 128f))));
            let _e448 = p_1[3u];
            let _e450 = q_2[3u];
            let _e454 = direct;
            source = ((1f - (0.12f * max(_e448, _e450))) + (1.1f * _e454));
            let _e457 = transmission;
            let _e458 = nextT;
            let _e460 = source;
            let _e462 = scatter;
            scatter = (_e462 + ((_e457 - _e458) * _e460));
            let _e464 = (*lamp);
            let _e466 = pos;
            toLamp = (_e464.xyz - _e466);
            let _e468 = toLamp;
            let _e469 = toLamp;
            d2_ = dot(_e468, _e469);
            let _e472 = (*lamp)[3u];
            let _e473 = (_e472 > 0f);
            phi_1159_ = _e473;
            if _e473 {
                let _e474 = d2_;
                let _e476 = (*lamp)[3u];
                let _e478 = (*lamp)[3u];
                phi_1159_ = (_e474 < (_e476 * _e478));
            }
            let _e482 = phi_1159_;
            if _e482 {
                let _e483 = pos;
                let _e484 = gridLo;
                let _e486 = gridScale;
                uv_1 = clamp((((_e483 - _e484) * _e486) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e490 = uv_1;
                cell = min(floor(_e490), vec3<f32>(6f, 6f, 1f));
                let _e493 = uv_1;
                let _e494 = cell;
                w = (_e493 - _e494);
                let _e497 = cell[0u];
                x_1 = i32(_e497);
                let _e499 = x_1;
                if (_e499 < 4i) {
                    let _e501 = x_1;
                    let _e504 = (*maskA)[(_e501 & 3i)];
                    local = _e504;
                } else {
                    let _e505 = x_1;
                    let _e508 = (*maskB)[(_e505 & 3i)];
                    local = _e508;
                }
                let _e509 = local;
                a0_ = _e509;
                let _e510 = x_1;
                if (_e510 < 3i) {
                    let _e512 = x_1;
                    let _e516 = (*maskA)[((_e512 + 1i) & 3i)];
                    local_1 = _e516;
                } else {
                    let _e517 = x_1;
                    let _e521 = (*maskB)[((_e517 + 1i) & 3i)];
                    local_1 = _e521;
                }
                let _e522 = local_1;
                a1_ = _e522;
                let _e523 = a0_;
                let _e524 = a1_;
                let _e525 = a0_;
                let _e526 = a1_;
                let _e529 = cell[1u];
                let _e532 = cell[2u];
                packedBits = ((vec4<f32>(_e523, _e524, _e525, _e526) * exp2((-(_e529) - (8f * _e532)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e538 = packedBits;
                bits = floor(_e538);
                let _e540 = bits;
                shifted = floor((_e540 * 0.5f));
                let _e543 = bits;
                let _e544 = shifted;
                let _e547 = shifted;
                let _e548 = shifted;
                let _e554 = w[1u];
                vis = mix((_e543 - (_e544 * 2f)), (_e547 - (floor((_e548 * 0.5f)) * 2f)), vec4(_e554));
                let _e557 = vis;
                let _e559 = vis;
                let _e562 = w[0u];
                slices = mix(_e557.xz, _e559.yw, vec2(_e562));
                let _e566 = slices[0u];
                let _e568 = slices[1u];
                let _e570 = w[2u];
                visibility = mix(_e566, _e568, _e570);
                let _e572 = d2_;
                let _e574 = (*lamp)[3u];
                let _e576 = (*lamp)[3u];
                radial = (1f - (_e572 / (_e574 * _e576)));
                let _e580 = direction;
                let _e581 = toLamp;
                let _e583 = d2_;
                mu = (dot(_e580, _e581) / sqrt((_e583 + 64f)));
                let _e587 = mu;
                denom = (1.2025f - (0.9f * _e587));
                let _e590 = denom;
                let _e591 = denom;
                phase = (0.7975f / (_e590 * sqrt(_e591)));
                let _e595 = transmission;
                let _e596 = nextT;
                let _e598 = visibility;
                let _e600 = radial;
                let _e602 = radial;
                let _e604 = phase;
                let _e606 = shaft;
                shaft = (_e606 + (((((_e595 - _e596) * _e598) * _e600) * _e602) * _e604));
            }
            let _e608 = nextT;
            transmission = _e608;
            continue;
        } else {
            break;
        }
        continuing {
            let _e609 = i;
            i = (_e609 + 1i);
        }
    }
    let _e611 = transmission;
    let _e612 = scatter;
    let _e613 = shaft;
    return vec3<f32>(_e611, _e612, _e613);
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
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_59: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1463_: bool;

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
    param_56 = 0u;
    let _e238 = frag_tex_coord0_1;
    param_57 = _e238;
    param_58 = 0i;
    let _e239 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor0_ = _e239;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e244 = sampledColor0_;
    let _e245 = frag_color;
    color0_ = (_e244 * _e245);
    let _e247 = color0_;
    base = _e247;
    let _e248 = color0_;
    base = _e248;
    let _e249 = base;
    param_59 = _e249.xyz;
    let _e251 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_59));
    base[0u] = _e251.x;
    base[1u] = _e251.y;
    base[2u] = _e251.z;
    phi_1463_ = override_type_3_1;
    if override_type_3_1 {
        let _e259 = unnamed.worldLightParams;
        phi_1463_ = any((_e259.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e264 = phi_1463_;
    if _e264 {
        let _e267 = unnamed.worldLightParams[1u];
        wetness = clamp(_e267, 0f, 1f);
        let _e271 = unnamed.worldLightParams[2u];
        frost = clamp(_e271, 0f, 1f);
        let _e273 = base;
        luminance = dot(_e273.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e276 = wetness;
        let _e278 = base;
        let _e280 = (_e278.xyz * mix(1f, 0.82f, _e276));
        base[0u] = _e280.x;
        base[1u] = _e280.y;
        base[2u] = _e280.z;
        let _e287 = base;
        let _e289 = luminance;
        let _e291 = luminance;
        let _e293 = luminance;
        let _e295 = frost;
        let _e298 = mix(_e287.xyz, vec3<f32>((_e289 * 0.88f), (_e291 * 0.94f), _e293), vec3((_e295 * 0.55f)));
        base[0u] = _e298.x;
        base[1u] = _e298.y;
        base[2u] = _e298.z;
    }
    let _e307 = unnamed.materialFactors[0u];
    if (_e307 >= 0f) {
        let _e310 = unnamed.materialBaseColor;
        let _e311 = base;
        base = (_e311 * _e310);
    }
    let _e313 = color0_;
    let _e316 = unnamed.emissionRadiance;
    let _e319 = base;
    let _e321 = (_e319.xyz + (_e313.xyz * _e316.xyz));
    base[0u] = _e321.x;
    base[1u] = _e321.y;
    base[2u] = _e321.z;
    let _e328 = wired_advanced_fog_enabled_u0028_();
    if _e328 {
        let _e329 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e329;
        if override_type_3_2 {
            let _e330 = fogAmount;
            let _e332 = base;
            let _e334 = (_e332.xyz * (1f - _e330));
            base[0u] = _e334.x;
            base[1u] = _e334.y;
            base[2u] = _e334.z;
        } else {
            if override_type_3_3 {
                let _e341 = fogAmount;
                let _e343 = base;
                base = (_e343 * (1f - _e341));
            } else {
                if override_type_3_4 {
                    let _e345 = fogAmount;
                    let _e348 = base[3u];
                    base[3u] = (_e348 * (1f - _e345));
                } else {
                    let _e351 = base;
                    let _e354 = unnamed.advancedFogColorDensity;
                    let _e356 = fogAmount;
                    let _e358 = mix(_e351.xyz, _e354.xyz, vec3(_e356));
                    base[0u] = _e358.x;
                    base[1u] = _e358.y;
                    base[2u] = _e358.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e365 = base;
            let _e368 = fog[3u];
            let _e370 = (_e365.xyz * (1f - _e368));
            base[0u] = _e370.x;
            base[1u] = _e370.y;
            base[2u] = _e370.z;
        } else {
            if override_type_3_6 {
                let _e377 = base;
                let _e379 = fog[3u];
                base = (_e377 * (1f - _e379));
            } else {
                if override_type_3_7 {
                    let _e383 = base[3u];
                    let _e385 = fog[3u];
                    base[3u] = (_e383 * (1f - _e385));
                } else {
                    let _e389 = base;
                    let _e390 = fog;
                    let _e392 = fog[3u];
                    base = mix(_e389, _e390, vec4(_e392));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e396 = base[3u];
        if (_e396 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e398 = base;
            let _e400 = base;
            if (dot(_e398.xyz, _e400.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e404 = base;
    out_color = _e404;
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
