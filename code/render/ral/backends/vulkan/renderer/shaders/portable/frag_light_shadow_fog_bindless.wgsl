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
    _pad_to_packed_indices: array<vec4<f32>, 8>,
    packed_indices: array<vec4<u32>, 3>,
    _pad_worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(3) override alpha_to_coverage: i32 = 0i;
override override_type_10_: bool = (alpha_to_coverage != 0i);
@id(0) override alpha_test_func: i32 = 0i;
override override_type_10_1: bool = (alpha_test_func == 1i);
override override_type_10_2: bool = (alpha_test_func == 2i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_10_3: bool = (alpha_test_func == 3i);
override override_type_10_4: bool = (alpha_test_func == 1i);
override override_type_10_5: bool = (alpha_test_func == 2i);
override override_type_10_6: bool = (alpha_test_func == 3i);
@id(5) override abs_light: i32 = 0i;
override override_type_10_7: bool = (abs_light != 0i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;

@group(2) @binding(0)
var shadowMap: texture_2d_array<f32>;
@group(2) @binding(32)
var shadowMap_sampler: sampler;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> L_1: vec4<f32>;
var<private> V_1: vec4<f32>;
var<private> shadowData_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e135 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e135 + 0.5f));
    let _e140 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e142 = fogType;
    let _e145 = fogType;
    return (((_e140 > 0.5f) && (_e142 >= 1i)) && (_e145 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e135 = wired_advanced_fog_enabled_u0028_();
    if !(_e135) {
        return 0f;
    }
    let _e138 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e138, 0.000001f));
    let _e143 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e143 + 0.5f));
    let _e146 = fogType_1;
    if (_e146 == 1i) {
        let _e150 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e150 <= 0f) {
            return 0f;
        }
        let _e152 = viewDepth;
        let _e155 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e152 / _e155), 0f, 1f);
    }
    let _e160 = unnamed.advancedFogColorDensity[3u];
    let _e162 = viewDepth;
    opticalDepth = (max(_e160, 0f) * _e162);
    let _e164 = fogType_1;
    if (_e164 == 2i) {
        let _e166 = opticalDepth;
        return clamp((1f - exp(-(_e166))), 0f, 1f);
    }
    let _e171 = opticalDepth;
    let _e172 = opticalDepth;
    return clamp((1f - exp(-((_e171 * _e172)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e139 = (*worldDepth);
    let _e140 = (*receiver);
    let _e141 = (*bias);
    world = select(1f, 0.88f, (_e139 < (_e140 - _e141)));
    let _e145 = world;
    let _e146 = (*shell);
    let _e147 = world;
    filtered = (_e145 + ((_e146 - _e147) * 0.35f));
    let _e151 = (*opaque);
    let _e152 = filtered;
    let _e154 = (*opaque);
    let _e155 = filtered;
    return select(_e155, _e154, (_e151 < _e152));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_119_: bool;

    let _e139 = (*receiver_1);
    let _e140 = (*bias_1);
    z = (_e139 - _e140);
    let _e142 = (*worldDepth_1);
    let _e143 = z;
    world_1 = select(1f, 0.88f, (_e142 < _e143));
    let _e146 = (*modelDepth);
    let _e147 = z;
    let _e148 = (_e146 >= _e147);
    phi_119_ = _e148;
    if !(_e148) {
        let _e150 = (*worldDepth_1);
        let _e151 = (*modelDepth);
        let _e153 = (*worldDepth_1);
        let _e154 = z;
        phi_119_ = ((_e150 > _e151) && (_e153 < _e154));
    }
    let _e158 = phi_119_;
    if _e158 {
        let _e159 = world_1;
        return _e159;
    }
    let _e160 = (*receiver_1);
    let _e161 = (*modelDepth);
    gap = ((_e160 - _e161) * 8192f);
    let _e164 = world_1;
    let _e165 = gap;
    return (_e164 * (0.48f + (0.52f * smoothstep(80f, 112f, _e165))));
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

    let _e168 = (*receiver_2);
    let _e169 = (*bias_2);
    z_1 = (_e168 - _e169);
    let _e171 = (*d00_);
    let _e172 = z_1;
    let _e174 = (*d10_);
    let _e175 = z_1;
    let _e178 = (*d01_);
    let _e179 = z_1;
    let _e182 = (*d11_);
    let _e183 = z_1;
    if ((((_e171 >= _e172) && (_e174 >= _e175)) && (_e178 >= _e179)) && (_e182 >= _e183)) {
        let _e186 = (*worldDepth_2);
        let _e187 = z_1;
        return select(1f, 0.88f, (_e186 < _e187));
    }
    let _e190 = (*worldDepth_2);
    param = _e190;
    let _e191 = (*d00_);
    param_1 = _e191;
    let _e192 = (*receiver_2);
    param_2 = _e192;
    let _e193 = (*bias_2);
    param_3 = _e193;
    let _e194 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e194;
    let _e195 = (*worldDepth_2);
    param_4 = _e195;
    let _e196 = (*d10_);
    param_5 = _e196;
    let _e197 = (*receiver_2);
    param_6 = _e197;
    let _e198 = (*bias_2);
    param_7 = _e198;
    let _e199 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e199;
    let _e200 = (*worldDepth_2);
    param_8 = _e200;
    let _e201 = (*d01_);
    param_9 = _e201;
    let _e202 = (*receiver_2);
    param_10 = _e202;
    let _e203 = (*bias_2);
    param_11 = _e203;
    let _e204 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e204;
    let _e205 = (*worldDepth_2);
    param_12 = _e205;
    let _e206 = (*d11_);
    param_13 = _e206;
    let _e207 = (*receiver_2);
    param_14 = _e207;
    let _e208 = (*bias_2);
    param_15 = _e208;
    let _e209 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e209;
    let _e210 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e210);
    let _e212 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e212);
    let _e214 = a;
    let _e215 = b;
    let _e216 = a;
    let _e218 = (*x);
    row0_ = (_e214 + ((_e215 - _e216) * _e218));
    let _e221 = c;
    let _e222 = d;
    let _e223 = c;
    let _e225 = (*x);
    row1_ = (_e221 + ((_e222 - _e223) * _e225));
    let _e228 = row0_;
    let _e229 = row1_;
    let _e230 = row0_;
    let _e232 = (*y);
    mean = (_e228 + ((_e229 - _e230) * _e232));
    let _e235 = a;
    let _e236 = a;
    let _e238 = b;
    let _e239 = b;
    let _e241 = a;
    let _e242 = a;
    let _e245 = (*x);
    sq0_ = ((_e235 * _e236) + (((_e238 * _e239) - (_e241 * _e242)) * _e245));
    let _e248 = c;
    let _e249 = c;
    let _e251 = d;
    let _e252 = d;
    let _e254 = c;
    let _e255 = c;
    let _e258 = (*x);
    sq1_ = ((_e248 * _e249) + (((_e251 * _e252) - (_e254 * _e255)) * _e258));
    let _e261 = sq0_;
    let _e262 = sq1_;
    let _e263 = sq0_;
    let _e265 = (*y);
    let _e268 = mean;
    let _e269 = mean;
    variance = ((_e261 + ((_e262 - _e263) * _e265)) - (_e268 * _e269));
    let _e272 = mean;
    let _e273 = variance;
    return (_e272 - (1.75f * _e273));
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

    let _e146 = (*q);
    let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
    let _e153 = (*q);
    let _e154 = (_e153 + vec3<i32>(1i, 0i, 0i));
    let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
    let _e161 = (*q);
    let _e162 = (_e161 + vec3<i32>(0i, 1i, 0i));
    let _e168 = textureLoad(shadowMap, vec2<i32>(_e162.x, _e162.y), i32(_e162.z), 0i);
    let _e169 = (*q);
    let _e170 = (_e169 + vec3<i32>(1i, 1i, 0i));
    let _e176 = textureLoad(shadowMap, vec2<i32>(_e170.x, _e170.y), i32(_e170.z), 0i);
    let _e177 = (*world_2);
    param_16 = _e177;
    param_17 = _e152.x;
    param_18 = _e160.x;
    param_19 = _e168.x;
    param_20 = _e176.x;
    let _e183 = (*f)[0u];
    param_21 = _e183;
    let _e185 = (*f)[1u];
    param_22 = _e185;
    let _e186 = (*z_2);
    param_23 = _e186;
    let _e187 = (*bias_3);
    param_24 = _e187;
    let _e188 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e188;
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
    var phi_412_: bool;
    var phi_419_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e160 = c_1;
        if (_e160 < 3i) {
            let _e162 = c_1;
            let _e165 = unnamed.cascadeMVP[_e162];
            let _e166 = (*worldPos);
            p = (_e165 * vec4<f32>(_e166.x, _e166.y, _e166.z, 1f)).xyz;
            let _e174 = p[0u];
            let _e177 = p[1u];
            let _e180 = (max(abs(_e174), abs(_e177)) >= 0.99f);
            phi_412_ = _e180;
            if !(_e180) {
                let _e183 = p[2u];
                phi_412_ = (_e183 <= 0f);
            }
            let _e186 = phi_412_;
            phi_419_ = _e186;
            if !(_e186) {
                let _e189 = p[2u];
                phi_419_ = (_e189 >= 1f);
            }
            let _e192 = phi_419_;
            if _e192 {
                continue;
            }
            let _e193 = c_1;
            (*outCascade) = _e193;
            let _e194 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e194).y;
            let _e197 = p;
            let _e201 = edge;
            texel = ((_e197.xy + vec2(1f)) * (0.5f * f32(_e201)));
            let _e205 = texel;
            let _e206 = vec2<i32>(_e205);
            let _e207 = c_1;
            let _e210 = vec3<i32>(_e206.x, _e206.y, _e207);
            let _e216 = textureLoad(shadowMap, vec2<i32>(_e210.x, _e210.y), i32(_e210.z), 0i);
            world_3 = _e216.x;
            let _e218 = texel;
            let _e221 = vec2<i32>((_e218 - vec2(0.5f)));
            let _e222 = c_1;
            let _e226 = edge;
            q_1 = (vec3<i32>(_e221.x, _e221.y, _e222) + vec3<i32>(_e226, 0i, 0i));
            let _e229 = texel;
            f_1 = fract((_e229 - vec2(0.5f)));
            let _e233 = c_1;
            let _e234 = c_1;
            bias_4 = ((1.5f + (f32((_e233 * _e234)) * 2f)) / 8192f);
            let _e240 = q_1;
            param_25 = _e240;
            let _e241 = f_1;
            param_26 = _e241;
            let _e242 = world_3;
            param_27 = _e242;
            let _e244 = p[2u];
            param_28 = _e244;
            let _e245 = bias_4;
            param_29 = _e245;
            let _e246 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e246;
            let _e249 = unnamed.cascadeSplits[3u];
            if (_e249 <= 0f) {
                let _e251 = opaque_1;
                return _e251;
            }
            let _e252 = q_1;
            let _e253 = edge;
            param_30 = (_e252 + vec3<i32>(_e253, 0i, 0i));
            let _e256 = f_1;
            param_31 = _e256;
            let _e257 = world_3;
            param_32 = _e257;
            let _e259 = p[2u];
            param_33 = _e259;
            let _e260 = bias_4;
            param_34 = _e260;
            let _e261 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e261;
            let _e262 = opaque_1;
            param_35 = _e262;
            let _e263 = shell_1;
            param_36 = _e263;
            let _e264 = world_3;
            param_37 = _e264;
            let _e266 = p[2u];
            param_38 = _e266;
            let _e267 = bias_4;
            param_39 = _e267;
            let _e268 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e268;
        } else {
            break;
        }
        continuing {
            let _e269 = c_1;
            c_1 = (_e269 + 1i);
        }
    }
    return 1f;
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e144 = unnamed.packed_indices[0i][0u];
    let _e150 = unnamed.packed_indices[0i][0u];
    let _e155 = textureDimensions(wired_bindless_images[(_e144 & 4095u)], 0i);
    ts = vec2<i32>(_e155);
    let _e158 = (*tc)[0u];
    let _e160 = ts[0u];
    let _e163 = dpdx((_e158 * f32(_e160)));
    dx = max(abs(_e163), 0.001f);
    let _e167 = (*tc)[1u];
    let _e169 = ts[1u];
    let _e172 = dpdy((_e167 * f32(_e169)));
    dy = max(abs(_e172), 0.001f);
    let _e175 = dx;
    let _e176 = dy;
    dxy = max(_e175, _e176);
    let _e178 = dxy;
    scale = max((1f / _e178), 1f);
    let _e181 = (*threshold);
    let _e182 = (*alpha);
    let _e183 = (*threshold);
    let _e185 = scale;
    ac = (_e181 + ((_e182 - _e183) * _e185));
    let _e188 = ac;
    return _e188;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e136 = (*c_2);
    (*c_2) = max(_e136, vec3<f32>(0f, 0f, 0f));
    let _e138 = (*c_2);
    cutoff = (_e138 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e140 = (*c_2);
    lo = (_e140 / vec3(12.92f));
    let _e143 = (*c_2);
    hi = pow(((_e143 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e148 = hi;
    let _e149 = lo;
    let _e150 = cutoff;
    return mix(_e148, _e149, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e150));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_40: vec3<f32>;

    let _e137 = (*role);
    let _e139 = (*role);
    let _e144 = unnamed.packed_indices[(_e137 / 4u)][(_e139 % 4u)];
    let _e147 = (*role);
    let _e149 = (*role);
    let _e154 = unnamed.packed_indices[(_e147 / 4u)][(_e149 % 4u)];
    let _e159 = (*uv);
    let _e160 = textureSample(wired_bindless_images[(_e144 & 4095u)], wired_bindless_samplers[((_e154 >> bitcast<u32>(12i)) & 255u)], _e159);
    c_3 = _e160;
    let _e161 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e161))) != 0i) {
        let _e166 = c_3;
        return _e166;
    }
    let _e167 = c_3;
    param_40 = _e167.xyz;
    let _e169 = sRGBToLinear_u0028_vf3_u003b((&param_40));
    c_3[0u] = _e169.x;
    c_3[1u] = _e169.y;
    c_3[2u] = _e169.z;
    let _e176 = c_3;
    return _e176;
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
    var scale_1: vec4<f32>;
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
    var phi_1127_: bool;

    let _e200 = (*lower);
    lo_1 = _e200.xyz;
    let _e202 = (*upper);
    hi_1 = _e202.xyz;
    let _e204 = (*ray);
    let _e207 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e204)) / max(abs(_e207), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e211 = lo_1;
    let _e212 = (*eye);
    let _e214 = inv;
    a_1 = ((_e211 - _e212) * _e214);
    let _e216 = hi_1;
    let _e217 = (*eye);
    let _e219 = inv;
    b_1 = ((_e216 - _e217) * _e219);
    let _e221 = a_1;
    let _e222 = b_1;
    nearT = min(_e221, _e222);
    let _e224 = a_1;
    let _e225 = b_1;
    farT = max(_e224, _e225);
    let _e228 = nearT[0u];
    let _e230 = nearT[1u];
    let _e232 = nearT[2u];
    enter = max(0f, max(_e228, max(_e230, _e232)));
    let _e237 = farT[0u];
    let _e239 = farT[1u];
    let _e241 = farT[2u];
    leave = min(1f, min(_e237, min(_e239, _e241)));
    let _e245 = leave;
    let _e246 = enter;
    if (_e245 <= _e246) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e249 = (*lower)[3u];
    let _e251 = scale_1;
    p_1 = floor((vec4(_e249) / _e251));
    let _e255 = (*upper)[3u];
    let _e257 = scale_1;
    q_2 = floor((vec4(_e255) / _e257));
    let _e260 = p_1;
    let _e261 = p_1;
    p_1 = ((_e260 - (floor((_e261 / vec4(64f))) * 64f)) / vec4(63f));
    let _e269 = q_2;
    let _e270 = q_2;
    q_2 = ((_e269 - (floor((_e270 / vec4(64f))) * 64f)) / vec4(63f));
    let _e278 = hi_1;
    let _e279 = lo_1;
    extent = ((_e278 - _e279) + vec3<f32>(0f, 0f, 128f));
    let _e282 = lo_1;
    let _e283 = p_1;
    let _e285 = extent;
    lightA = (_e282 + (_e283.xyz * _e285));
    let _e288 = lo_1;
    let _e289 = q_2;
    let _e291 = extent;
    lightB = (_e288 + (_e289.xyz * _e291));
    let _e295 = hi_1[2u];
    let _e297 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e295 - _e297) * 0.4f)));
    let _e302 = (*ray);
    distanceToSurface = max(length(_e302), 0.0001f);
    let _e305 = (*ray);
    let _e306 = distanceToSurface;
    direction = (_e305 / vec3(_e306));
    let _e309 = leave;
    let _e310 = enter;
    strideT = ((_e309 - _e310) * 0.25f);
    let _e313 = distanceToSurface;
    let _e314 = strideT;
    let _e316 = (*extinction);
    stepStops = ((_e313 * _e314) * _e316);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e318 = lo_1;
    let _e319 = (*lamp);
    let _e322 = (*lamp)[3u];
    gridLo = max(_e318, (_e319.xyz - vec3(_e322)));
    let _e326 = hi_1;
    let _e327 = (*lamp);
    let _e330 = (*lamp)[3u];
    gridHi = min(_e326, (_e327.xyz + vec3(_e330)));
    let _e334 = gridHi;
    let _e335 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e334 - _e335), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e339 = i;
        if (_e339 < 4i) {
            let _e341 = (*eye);
            let _e342 = (*ray);
            let _e343 = enter;
            let _e344 = i;
            let _e347 = strideT;
            pos = (_e341 + (_e342 * (_e343 + ((f32(_e344) + 0.5f) * _e347))));
            let _e353 = hi_1[2u];
            let _e355 = pos[2u];
            height = max((_e353 - _e355), 0f);
            let _e358 = pos;
            fold = sin(dot(_e358, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e361 = fold;
            let _e362 = pos;
            let _e364 = fold;
            strata = (_e361 * sin((dot(_e362, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e364)));
            let _e368 = height;
            let _e369 = strata;
            layer = max(0f, (_e368 * (1f + (0.32f * _e369))));
            let _e374 = edge_1;
            let _e375 = layer;
            let _e377 = height;
            let _e383 = strata;
            density = ((smoothstep(0f, _e374, _e375) * (0.78f + (0.42f * min((_e377 / 64f), 1f)))) * (1f + (0.22f * _e383)));
            let _e387 = transmission;
            let _e388 = stepStops;
            let _e390 = density;
            nextT = (_e387 * exp2((-(_e388) * _e390)));
            let _e394 = lightA;
            let _e395 = pos;
            da = (_e394 - _e395);
            let _e397 = lightB;
            let _e398 = pos;
            db = (_e397 - _e398);
            let _e400 = da;
            let _e401 = da;
            fallA = (16384f / (16384f + dot(_e400, _e401)));
            let _e405 = db;
            let _e406 = db;
            fallB = (16384f / (16384f + dot(_e405, _e406)));
            let _e411 = p_1[3u];
            let _e412 = fallA;
            let _e414 = direction;
            let _e415 = da;
            let _e418 = fallA;
            let _e425 = q_2[3u];
            let _e426 = fallB;
            let _e428 = direction;
            let _e429 = db;
            let _e432 = fallB;
            direct = (((_e411 * _e412) * (1f + (((0.65f * dot(_e414, _e415)) * sqrt(_e418)) / 128f))) + ((_e425 * _e426) * (1f + (((0.65f * dot(_e428, _e429)) * sqrt(_e432)) / 128f))));
            let _e440 = p_1[3u];
            let _e442 = q_2[3u];
            let _e446 = direct;
            source = ((1f - (0.12f * max(_e440, _e442))) + (1.1f * _e446));
            let _e449 = transmission;
            let _e450 = nextT;
            let _e452 = source;
            let _e454 = scatter;
            scatter = (_e454 + ((_e449 - _e450) * _e452));
            let _e456 = (*lamp);
            let _e458 = pos;
            toLamp = (_e456.xyz - _e458);
            let _e460 = toLamp;
            let _e461 = toLamp;
            d2_ = dot(_e460, _e461);
            let _e464 = (*lamp)[3u];
            let _e465 = (_e464 > 0f);
            phi_1127_ = _e465;
            if _e465 {
                let _e466 = d2_;
                let _e468 = (*lamp)[3u];
                let _e470 = (*lamp)[3u];
                phi_1127_ = (_e466 < (_e468 * _e470));
            }
            let _e474 = phi_1127_;
            if _e474 {
                let _e475 = pos;
                let _e476 = gridLo;
                let _e478 = gridScale;
                uv_1 = clamp((((_e475 - _e476) * _e478) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e482 = uv_1;
                cell = min(floor(_e482), vec3<f32>(6f, 6f, 1f));
                let _e485 = uv_1;
                let _e486 = cell;
                w = (_e485 - _e486);
                let _e489 = cell[0u];
                x_1 = i32(_e489);
                let _e491 = x_1;
                if (_e491 < 4i) {
                    let _e493 = x_1;
                    let _e496 = (*maskA)[(_e493 & 3i)];
                    local = _e496;
                } else {
                    let _e497 = x_1;
                    let _e500 = (*maskB)[(_e497 & 3i)];
                    local = _e500;
                }
                let _e501 = local;
                a0_ = _e501;
                let _e502 = x_1;
                if (_e502 < 3i) {
                    let _e504 = x_1;
                    let _e508 = (*maskA)[((_e504 + 1i) & 3i)];
                    local_1 = _e508;
                } else {
                    let _e509 = x_1;
                    let _e513 = (*maskB)[((_e509 + 1i) & 3i)];
                    local_1 = _e513;
                }
                let _e514 = local_1;
                a1_ = _e514;
                let _e515 = a0_;
                let _e516 = a1_;
                let _e517 = a0_;
                let _e518 = a1_;
                let _e521 = cell[1u];
                let _e524 = cell[2u];
                packedBits = ((vec4<f32>(_e515, _e516, _e517, _e518) * exp2((-(_e521) - (8f * _e524)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e530 = packedBits;
                bits = floor(_e530);
                let _e532 = bits;
                shifted = floor((_e532 * 0.5f));
                let _e535 = bits;
                let _e536 = shifted;
                let _e539 = shifted;
                let _e540 = shifted;
                let _e546 = w[1u];
                vis = mix((_e535 - (_e536 * 2f)), (_e539 - (floor((_e540 * 0.5f)) * 2f)), vec4(_e546));
                let _e549 = vis;
                let _e551 = vis;
                let _e554 = w[0u];
                slices = mix(_e549.xz, _e551.yw, vec2(_e554));
                let _e558 = slices[0u];
                let _e560 = slices[1u];
                let _e562 = w[2u];
                visibility = mix(_e558, _e560, _e562);
                let _e564 = d2_;
                let _e566 = (*lamp)[3u];
                let _e568 = (*lamp)[3u];
                radial = (1f - (_e564 / (_e566 * _e568)));
                let _e572 = direction;
                let _e573 = toLamp;
                let _e575 = d2_;
                mu = (dot(_e572, _e573) / sqrt((_e575 + 64f)));
                let _e579 = mu;
                denom = (1.2025f - (0.9f * _e579));
                let _e582 = denom;
                let _e583 = denom;
                phase = (0.7975f / (_e582 * sqrt(_e583)));
                let _e587 = transmission;
                let _e588 = nextT;
                let _e590 = visibility;
                let _e592 = radial;
                let _e594 = radial;
                let _e596 = phase;
                let _e598 = shaft;
                shaft = (_e598 + (((((_e587 - _e588) * _e590) * _e592) * _e594) * _e596));
            }
            let _e600 = nextT;
            transmission = _e600;
            continue;
        } else {
            break;
        }
        continuing {
            let _e601 = i;
            i = (_e601 + 1i);
        }
    }
    let _e603 = transmission;
    let _e604 = scatter;
    let _e605 = shaft;
    return vec3<f32>(_e603, _e604, _e605);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_41: vec3<f32>;
    var param_42: vec3<f32>;
    var param_43: vec4<f32>;
    var param_44: vec4<f32>;
    var param_45: f32;
    var param_46: vec4<f32>;
    var param_47: vec4<f32>;
    var param_48: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_49: u32;
    var param_50: vec2<f32>;
    var param_51: i32;
    var param_52: f32;
    var param_53: f32;
    var param_54: vec2<f32>;
    var param_55: f32;
    var param_56: f32;
    var param_57: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_58: vec3<f32>;
    var param_59: f32;
    var param_60: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local_2: vec3<f32>;
    var local_3: vec3<f32>;

    let _e173 = unnamed.fogEyeT[3u];
    if (_e173 > 0f) {
        let _e175 = fog_tex_coord_1;
        let _e177 = unnamed.fogEyeT;
        let _e181 = unnamed.fogEyeT;
        param_41 = _e181.xyz;
        param_42 = (_e175 - _e177.xyz);
        let _e184 = unnamed.fogDistanceVector;
        param_43 = _e184;
        let _e186 = unnamed.fogDepthVector;
        param_44 = _e186;
        let _e189 = unnamed.fogEyeT[3u];
        param_45 = _e189;
        param_46 = vec4<f32>(0f, 0f, 0f, 0f);
        param_47 = vec4<f32>(0f, 0f, 0f, 0f);
        param_48 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e190 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_41), (&param_42), (&param_43), (&param_44), (&param_45), (&param_46), (&param_47), (&param_48));
        transfer = _e190;
        let _e192 = transfer[0u];
        opacity = (1f - _e192);
        let _e195 = transfer[1u];
        let _e196 = opacity;
        let _e199 = vec3((_e195 / max(_e196, 0.000001f)));
        let _e200 = opacity;
        fog = vec4<f32>(_e199.x, _e199.y, _e199.z, _e200);
    } else {
        let _e208 = unnamed.packed_indices[0i][1u];
        let _e214 = unnamed.packed_indices[0i][1u];
        let _e219 = fog_tex_coord_1;
        let _e221 = textureSample(wired_bindless_images[(_e208 & 4095u)], wired_bindless_samplers[((_e214 >> bitcast<u32>(12i)) & 255u)], _e219.xy);
        fog = _e221;
    }
    let _e222 = frag_tex_coord_1;
    parallax_tc = _e222;
    let _e223 = N_1;
    Np = _e223;
    param_49 = 0u;
    let _e224 = parallax_tc;
    param_50 = _e224;
    param_51 = 0i;
    let _e225 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_49), (&param_50), (&param_51));
    base = _e225;
    if override_type_10_ {
        if override_type_10_1 {
            let _e227 = base[3u];
            base[3u] = select(0f, 1f, (_e227 > 0f));
        } else {
            if override_type_10_2 {
                let _e232 = base[3u];
                param_52 = alpha_test_value;
                param_53 = (1f - _e232);
                let _e234 = frag_tex_coord_1;
                param_54 = _e234;
                let _e235 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_52), (&param_53), (&param_54));
                base[3u] = _e235;
            } else {
                if override_type_10_3 {
                    param_55 = alpha_test_value;
                    let _e238 = base[3u];
                    param_56 = _e238;
                    let _e239 = frag_tex_coord_1;
                    param_57 = _e239;
                    let _e240 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_55), (&param_56), (&param_57));
                    base[3u] = _e240;
                }
            }
        }
    } else {
        if override_type_10_4 {
            let _e243 = base[3u];
            if (_e243 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_10_5 {
                let _e246 = base[3u];
                if (_e246 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_10_6 {
                    let _e249 = base[3u];
                    if (_e249 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e252 = unnamed.lightColor;
    lightColorRadius = _e252;
    let _e253 = L_1;
    nL = normalize(_e253.xyz);
    let _e256 = V_1;
    nV = normalize(_e256.xyz);
    let _e259 = L_1;
    let _e261 = L_1;
    let _e265 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e259.xyz, _e261.xyz) * _e265));
    let _e268 = intensFactor;
    if (_e268 <= 0f) {
        discard;
    }
    let _e270 = lightColorRadius;
    let _e272 = intensFactor;
    intens = (_e270.xyz * _e272);
    dbgCascade = 0i;
    let _e274 = shadowData_1;
    param_58 = _e274.xyz;
    let _e277 = shadowData_1[3u];
    param_59 = _e277;
    let _e278 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    let _e279 = param_60;
    dbgCascade = _e279;
    let _e280 = intens;
    intens = (_e280 * _e278);
    let _e282 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e282;
    let _e283 = wired_advanced_fog_enabled_u0028_();
    if !(_e283) {
        let _e286 = fog[3u];
        fogAmount = _e286;
    }
    let _e287 = fogAmount;
    let _e289 = base;
    let _e291 = (_e289.xyz * (1f - _e287));
    base[0u] = _e291.x;
    base[1u] = _e291.y;
    base[2u] = _e291.z;
    let _e298 = Np;
    let _e299 = nL;
    diffuse = dot(_e298, _e299);
    let _e301 = Np;
    let _e302 = nL;
    let _e303 = nV;
    specFactor = dot(_e301, normalize((_e302 + _e303)));
    if override_type_10_7 {
        let _e307 = diffuse;
        let _e308 = Np;
        let _e309 = nV;
        if ((_e307 * dot(_e308, _e309)) <= 0f) {
            discard;
        }
        let _e313 = diffuse;
        diffuse = abs(_e313);
        let _e315 = specFactor;
        specFactor = abs(_e315);
    } else {
        let _e317 = diffuse;
        diffuse = max(_e317, 0f);
        let _e319 = specFactor;
        specFactor = max(_e319, 0f);
    }
    let _e321 = specFactor;
    let _e325 = base;
    spec = ((vec4((pow(_e321, 10f) * 0.25f)) * _e325) * 0.8f);
    let _e328 = base;
    let _e329 = diffuse;
    let _e332 = spec;
    let _e334 = intens;
    out_color = (((_e328 * vec4(_e329)) + _e332) * vec4<f32>(_e334.x, _e334.y, _e334.z, 1f));
    let _e342 = unnamed.eyePos[3u];
    if (_e342 > 0.5f) {
        let _e344 = dbgCascade;
        if (_e344 == 0i) {
            local_2 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e346 = dbgCascade;
            if (_e346 == 1i) {
                local_3 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e348 = dbgCascade;
                local_3 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e348 == 2i)));
            }
            let _e352 = local_3;
            local_2 = _e352;
        }
        let _e353 = local_2;
        tint = _e353;
        let _e354 = tint;
        let _e355 = out_color;
        let _e357 = (_e355.xyz * _e354);
        out_color[0u] = _e357.x;
        out_color[1u] = _e357.y;
        out_color[2u] = _e357.z;
    }
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(2) L: vec4<f32>, @location(3) V: vec4<f32>, @location(6) shadowData: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    L_1 = L;
    V_1 = V;
    shadowData_1 = shadowData;
    main_1();
    let _e15 = out_color;
    return _e15;
}
