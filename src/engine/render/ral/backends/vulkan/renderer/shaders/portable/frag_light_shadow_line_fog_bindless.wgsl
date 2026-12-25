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

    let _e150 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e150 + 0.5f));
    let _e155 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e157 = fogType;
    let _e160 = fogType;
    return (((_e155 > 0.5f) && (_e157 >= 1i)) && (_e160 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e150 = wired_advanced_fog_enabled_u0028_();
    if !(_e150) {
        return 0f;
    }
    let _e153 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e153, 0.000001f));
    let _e158 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e158 + 0.5f));
    let _e161 = fogType_1;
    if (_e161 == 1i) {
        let _e165 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e165 <= 0f) {
            return 0f;
        }
        let _e167 = viewDepth;
        let _e170 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e167 / _e170), 0f, 1f);
    }
    let _e175 = unnamed.advancedFogColorDensity[3u];
    let _e177 = viewDepth;
    opticalDepth = (max(_e175, 0f) * _e177);
    let _e179 = fogType_1;
    if (_e179 == 2i) {
        let _e181 = opticalDepth;
        return clamp((1f - exp(-(_e181))), 0f, 1f);
    }
    let _e186 = opticalDepth;
    let _e187 = opticalDepth;
    return clamp((1f - exp(-((_e186 * _e187)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e150 = (*shell);
    filtered = (1f + ((_e150 - 1f) * 0.35f));
    let _e154 = (*opaque);
    let _e155 = filtered;
    let _e157 = (*opaque);
    let _e158 = filtered;
    return select(_e158, _e157, (_e154 < _e155));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_116_: bool;

    let _e153 = (*receiver);
    let _e154 = (*bias);
    z = (_e153 - _e154);
    let _e156 = (*modelDepth);
    let _e157 = z;
    let _e158 = (_e156 >= _e157);
    phi_116_ = _e158;
    if !(_e158) {
        let _e160 = (*worldDepth);
        let _e161 = (*modelDepth);
        let _e163 = (*worldDepth);
        let _e164 = z;
        phi_116_ = ((_e160 > _e161) && (_e163 < _e164));
    }
    let _e168 = phi_116_;
    if _e168 {
        return 1f;
    }
    let _e169 = (*receiver);
    let _e170 = (*modelDepth);
    gap = ((_e169 - _e170) * 8192f);
    let _e173 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e173)));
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

    let _e183 = (*receiver_1);
    let _e184 = (*bias_1);
    z_1 = (_e183 - _e184);
    let _e186 = (*d00_);
    let _e187 = (*d10_);
    let _e189 = (*d01_);
    let _e190 = (*d11_);
    let _e193 = z_1;
    if (min(min(_e186, _e187), min(_e189, _e190)) >= _e193) {
        return 1f;
    }
    let _e195 = (*worldDepth_1);
    param = _e195;
    let _e196 = (*d00_);
    param_1 = _e196;
    let _e197 = (*receiver_1);
    param_2 = _e197;
    let _e198 = (*bias_1);
    param_3 = _e198;
    let _e199 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e199;
    let _e200 = (*worldDepth_1);
    param_4 = _e200;
    let _e201 = (*d10_);
    param_5 = _e201;
    let _e202 = (*receiver_1);
    param_6 = _e202;
    let _e203 = (*bias_1);
    param_7 = _e203;
    let _e204 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e204;
    let _e205 = (*worldDepth_1);
    param_8 = _e205;
    let _e206 = (*d01_);
    param_9 = _e206;
    let _e207 = (*receiver_1);
    param_10 = _e207;
    let _e208 = (*bias_1);
    param_11 = _e208;
    let _e209 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e209;
    let _e210 = (*worldDepth_1);
    param_12 = _e210;
    let _e211 = (*d11_);
    param_13 = _e211;
    let _e212 = (*receiver_1);
    param_14 = _e212;
    let _e213 = (*bias_1);
    param_15 = _e213;
    let _e214 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e214;
    let _e215 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e215);
    let _e217 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e217);
    let _e219 = a;
    let _e220 = b;
    let _e221 = a;
    let _e223 = (*x);
    row0_ = (_e219 + ((_e220 - _e221) * _e223));
    let _e226 = c;
    let _e227 = d;
    let _e228 = c;
    let _e230 = (*x);
    row1_ = (_e226 + ((_e227 - _e228) * _e230));
    let _e233 = row0_;
    let _e234 = row1_;
    let _e235 = row0_;
    let _e237 = (*y);
    mean = (_e233 + ((_e234 - _e235) * _e237));
    let _e240 = a;
    let _e241 = a;
    let _e243 = b;
    let _e244 = b;
    let _e246 = a;
    let _e247 = a;
    let _e250 = (*x);
    sq0_ = ((_e240 * _e241) + (((_e243 * _e244) - (_e246 * _e247)) * _e250));
    let _e253 = c;
    let _e254 = c;
    let _e256 = d;
    let _e257 = d;
    let _e259 = c;
    let _e260 = c;
    let _e263 = (*x);
    sq1_ = ((_e253 * _e254) + (((_e256 * _e257) - (_e259 * _e260)) * _e263));
    let _e266 = sq0_;
    let _e267 = sq1_;
    let _e268 = sq0_;
    let _e270 = (*y);
    let _e273 = mean;
    let _e274 = mean;
    variance = ((_e266 + ((_e267 - _e268) * _e270)) - (_e273 * _e274));
    let _e277 = mean;
    let _e278 = variance;
    return (_e277 - (1.75f * _e278));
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

    let _e161 = (*q);
    let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
    let _e168 = (*q);
    let _e169 = (_e168 + vec3<i32>(1i, 0i, 0i));
    let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
    let _e176 = (*q);
    let _e177 = (_e176 + vec3<i32>(0i, 1i, 0i));
    let _e183 = textureLoad(shadowMap, vec2<i32>(_e177.x, _e177.y), i32(_e177.z), 0i);
    let _e184 = (*q);
    let _e185 = (_e184 + vec3<i32>(1i, 1i, 0i));
    let _e191 = textureLoad(shadowMap, vec2<i32>(_e185.x, _e185.y), i32(_e185.z), 0i);
    let _e192 = (*world);
    param_16 = _e192;
    param_17 = _e167.x;
    param_18 = _e175.x;
    param_19 = _e183.x;
    param_20 = _e191.x;
    let _e198 = (*f)[0u];
    param_21 = _e198;
    let _e200 = (*f)[1u];
    param_22 = _e200;
    let _e201 = (*z_2);
    param_23 = _e201;
    let _e202 = (*bias_2);
    param_24 = _e202;
    let _e203 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e203;
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c_1: i32;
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
    var phi_388_: bool;
    var phi_395_: bool;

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
            phi_388_ = _e192;
            if !(_e192) {
                let _e195 = p[2u];
                phi_388_ = (_e195 <= 0f);
            }
            let _e198 = phi_388_;
            phi_395_ = _e198;
            if !(_e198) {
                let _e201 = p[2u];
                phi_395_ = (_e201 >= 1f);
            }
            let _e204 = phi_395_;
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
            world_1 = _e228.x;
            let _e230 = texel;
            let _e233 = vec2<i32>((_e230 - vec2(0.5f)));
            let _e234 = c_1;
            let _e238 = edge;
            q_1 = (vec3<i32>(_e233.x, _e233.y, _e234) + vec3<i32>(_e238, 0i, 0i));
            let _e241 = texel;
            f_1 = fract((_e241 - vec2(0.5f)));
            let _e245 = c_1;
            let _e246 = c_1;
            bias_3 = ((1.5f + (f32((_e245 * _e246)) * 2f)) / 8192f);
            let _e252 = q_1;
            param_25 = _e252;
            let _e253 = f_1;
            param_26 = _e253;
            let _e254 = world_1;
            param_27 = _e254;
            let _e256 = p[2u];
            param_28 = _e256;
            let _e257 = bias_3;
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
            let _e269 = world_1;
            param_32 = _e269;
            let _e271 = p[2u];
            param_33 = _e271;
            let _e272 = bias_3;
            param_34 = _e272;
            let _e273 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e273;
            let _e274 = opaque_1;
            param_35 = _e274;
            let _e275 = shell_1;
            param_36 = _e275;
            let _e276 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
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

fn wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b(tag: ptr<function, f32>, axis: ptr<function, vec3<f32>>, toLight: ptr<function, vec3<f32>>, distance2_: ptr<function, f32>) -> vec2<f32> {
    var bits: u32;
    var inner: f32;
    var outer: f32;
    var fill: f32;
    var curve: u32;
    var cookie: u32;
    var bounce: f32;
    var cosine: f32;
    var cone: f32;
    var up: vec3<f32>;
    var right: vec3<f32>;
    var uv: vec2<f32>;
    var pattern: f32;
    var local: f32;
    var local_1: f32;
    var edge_1: f32;
    var radial: f32;
    var local_2: f32;
    var local_3: f32;

    let _e170 = (*tag);
    bits = (u32(-(_e170)) - 1u);
    let _e174 = bits;
    inner = (f32((_e174 & 63u)) / 63f);
    let _e178 = bits;
    outer = (f32(((_e178 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e184 = bits;
    fill = (f32(((_e184 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e190 = bits;
    curve = ((_e190 >> bitcast<u32>(16u)) & 3u);
    let _e194 = bits;
    cookie = ((_e194 >> bitcast<u32>(18u)) & 3u);
    let _e198 = bits;
    bounce = (f32(((_e198 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e204 = (*toLight);
    let _e206 = (*axis);
    cosine = dot(-(_e204), _e206);
    let _e208 = outer;
    let _e209 = inner;
    let _e210 = cosine;
    cone = smoothstep(_e208, _e209, _e210);
    let _e212 = cookie;
    let _e214 = cone;
    if ((_e212 != 0u) && (_e214 > 0f)) {
        let _e218 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e218) < 0.99f)));
        let _e223 = up;
        let _e224 = (*axis);
        right = normalize(cross(_e223, _e224));
        let _e227 = (*toLight);
        let _e228 = right;
        let _e230 = (*toLight);
        let _e231 = (*axis);
        let _e232 = right;
        let _e236 = cosine;
        uv = (vec2<f32>(dot(_e227, _e228), dot(_e230, cross(_e231, _e232))) / vec2(max(_e236, 0.05f)));
        let _e240 = cookie;
        if (_e240 == 1u) {
            let _e243 = uv[0u];
            let _e246 = uv[1u];
            local = min(abs(_e243), abs(_e246));
        } else {
            let _e249 = cookie;
            if (_e249 == 2u) {
                let _e251 = uv;
                let _e252 = uv;
                local_1 = abs((dot(_e251, _e252) - 0.24f));
            } else {
                let _e257 = uv[0u];
                local_1 = abs((abs(_e257) - 0.32f));
            }
            let _e261 = local_1;
            local = _e261;
        }
        let _e262 = local;
        pattern = _e262;
        let _e263 = pattern;
        let _e267 = cone;
        cone = (_e267 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e263))));
    }
    let _e269 = (*distance2_);
    edge_1 = max((1f - _e269), 0f);
    let _e272 = curve;
    if (_e272 == 0u) {
        let _e274 = edge_1;
        local_2 = _e274;
    } else {
        let _e275 = curve;
        if (_e275 == 1u) {
            let _e277 = edge_1;
            let _e278 = edge_1;
            local_3 = (_e277 * _e278);
        } else {
            let _e280 = edge_1;
            let _e281 = edge_1;
            let _e283 = curve;
            let _e286 = (*distance2_);
            local_3 = ((_e280 * _e281) / (1f + (select(12f, 4f, (_e283 == 2u)) * _e286)));
        }
        let _e290 = local_3;
        local_2 = _e290;
    }
    let _e291 = local_2;
    radial = _e291;
    let _e292 = radial;
    let _e293 = fill;
    let _e294 = cone;
    let _e297 = bounce;
    let _e298 = edge_1;
    let _e300 = edge_1;
    return vec2<f32>((_e292 * mix(_e293, 1f, _e294)), ((_e297 * _e298) * _e300));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e159 = unnamed.packed_indices[0i][0u];
    let _e165 = unnamed.packed_indices[0i][0u];
    let _e170 = textureDimensions(wired_bindless_images[(_e159 & 4095u)], 0i);
    ts = vec2<i32>(_e170);
    let _e173 = (*tc)[0u];
    let _e175 = ts[0u];
    let _e178 = dpdx((_e173 * f32(_e175)));
    dx = max(abs(_e178), 0.001f);
    let _e182 = (*tc)[1u];
    let _e184 = ts[1u];
    let _e187 = dpdy((_e182 * f32(_e184)));
    dy = max(abs(_e187), 0.001f);
    let _e190 = dx;
    let _e191 = dy;
    dxy = max(_e190, _e191);
    let _e193 = dxy;
    scale = max((1f / _e193), 1f);
    let _e196 = (*threshold);
    let _e197 = (*alpha);
    let _e198 = (*threshold);
    let _e200 = scale;
    ac = (_e196 + ((_e197 - _e198) * _e200));
    let _e203 = ac;
    return _e203;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e151 = (*c_2);
    (*c_2) = max(_e151, vec3<f32>(0f, 0f, 0f));
    let _e153 = (*c_2);
    cutoff = (_e153 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e155 = (*c_2);
    lo = (_e155 / vec3(12.92f));
    let _e158 = (*c_2);
    hi = pow(((_e158 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e163 = hi;
    let _e164 = lo;
    let _e165 = cutoff;
    return mix(_e163, _e164, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e165));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_37: vec3<f32>;

    let _e152 = (*role);
    let _e154 = (*role);
    let _e159 = unnamed.packed_indices[(_e152 / 4u)][(_e154 % 4u)];
    let _e162 = (*role);
    let _e164 = (*role);
    let _e169 = unnamed.packed_indices[(_e162 / 4u)][(_e164 % 4u)];
    let _e174 = (*uv_1);
    let _e175 = textureSample(wired_bindless_images[(_e159 & 4095u)], wired_bindless_samplers[((_e169 >> bitcast<u32>(12i)) & 255u)], _e174);
    c_3 = _e175;
    let _e176 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e176))) != 0i) {
        let _e181 = c_3;
        return _e181;
    }
    let _e182 = c_3;
    param_37 = _e182.xyz;
    let _e184 = sRGBToLinear_u0028_vf3_u003b((&param_37));
    c_3[0u] = _e184.x;
    c_3[1u] = _e184.y;
    c_3[2u] = _e184.z;
    let _e191 = c_3;
    return _e191;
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
    var edge_2: f32;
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
    var uv_2: vec3<f32>;
    var cell: vec3<f32>;
    var w: vec3<f32>;
    var x_1: i32;
    var a0_: f32;
    var local_4: f32;
    var a1_: f32;
    var local_5: f32;
    var packedBits: vec4<f32>;
    var bits_1: vec4<f32>;
    var shifted: vec4<f32>;
    var vis: vec4<f32>;
    var slices: vec2<f32>;
    var visibility: f32;
    var radial_1: f32;
    var mu: f32;
    var denom: f32;
    var phase: f32;
    var phi_1275_: bool;

    let _e215 = (*lower);
    lo_1 = _e215.xyz;
    let _e217 = (*upper);
    hi_1 = _e217.xyz;
    let _e219 = (*ray);
    let _e222 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e219)) / max(abs(_e222), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e226 = lo_1;
    let _e227 = (*eye);
    let _e229 = inv;
    a_1 = ((_e226 - _e227) * _e229);
    let _e231 = hi_1;
    let _e232 = (*eye);
    let _e234 = inv;
    b_1 = ((_e231 - _e232) * _e234);
    let _e236 = a_1;
    let _e237 = b_1;
    nearT = min(_e236, _e237);
    let _e239 = a_1;
    let _e240 = b_1;
    farT = max(_e239, _e240);
    let _e243 = nearT[0u];
    let _e245 = nearT[1u];
    let _e247 = nearT[2u];
    enter = max(0f, max(_e243, max(_e245, _e247)));
    let _e252 = farT[0u];
    let _e254 = farT[1u];
    let _e256 = farT[2u];
    leave = min(1f, min(_e252, min(_e254, _e256)));
    let _e260 = leave;
    let _e261 = enter;
    if (_e260 <= _e261) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e264 = (*lower)[3u];
    let _e266 = scale_1;
    p_1 = floor((vec4(_e264) / _e266));
    let _e270 = (*upper)[3u];
    let _e272 = scale_1;
    q_2 = floor((vec4(_e270) / _e272));
    let _e275 = p_1;
    let _e276 = p_1;
    p_1 = ((_e275 - (floor((_e276 / vec4(64f))) * 64f)) / vec4(63f));
    let _e284 = q_2;
    let _e285 = q_2;
    q_2 = ((_e284 - (floor((_e285 / vec4(64f))) * 64f)) / vec4(63f));
    let _e293 = hi_1;
    let _e294 = lo_1;
    extent = ((_e293 - _e294) + vec3<f32>(0f, 0f, 128f));
    let _e297 = lo_1;
    let _e298 = p_1;
    let _e300 = extent;
    lightA = (_e297 + (_e298.xyz * _e300));
    let _e303 = lo_1;
    let _e304 = q_2;
    let _e306 = extent;
    lightB = (_e303 + (_e304.xyz * _e306));
    let _e310 = hi_1[2u];
    let _e312 = lo_1[2u];
    edge_2 = max(0.001f, min(28f, ((_e310 - _e312) * 0.4f)));
    let _e317 = (*ray);
    distanceToSurface = max(length(_e317), 0.0001f);
    let _e320 = (*ray);
    let _e321 = distanceToSurface;
    direction = (_e320 / vec3(_e321));
    let _e324 = leave;
    let _e325 = enter;
    strideT = ((_e324 - _e325) * 0.25f);
    let _e328 = distanceToSurface;
    let _e329 = strideT;
    let _e331 = (*extinction);
    stepStops = ((_e328 * _e329) * _e331);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e333 = lo_1;
    let _e334 = (*lamp);
    let _e337 = (*lamp)[3u];
    gridLo = max(_e333, (_e334.xyz - vec3(_e337)));
    let _e341 = hi_1;
    let _e342 = (*lamp);
    let _e345 = (*lamp)[3u];
    gridHi = min(_e341, (_e342.xyz + vec3(_e345)));
    let _e349 = gridHi;
    let _e350 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e349 - _e350), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e354 = i;
        if (_e354 < 4i) {
            let _e356 = (*eye);
            let _e357 = (*ray);
            let _e358 = enter;
            let _e359 = i;
            let _e362 = strideT;
            pos = (_e356 + (_e357 * (_e358 + ((f32(_e359) + 0.5f) * _e362))));
            let _e368 = hi_1[2u];
            let _e370 = pos[2u];
            height = max((_e368 - _e370), 0f);
            let _e373 = pos;
            fold = sin(dot(_e373, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e376 = fold;
            let _e377 = pos;
            let _e379 = fold;
            strata = (_e376 * sin((dot(_e377, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e379)));
            let _e383 = height;
            let _e384 = strata;
            layer = max(0f, (_e383 * (1f + (0.32f * _e384))));
            let _e389 = edge_2;
            let _e390 = layer;
            let _e392 = height;
            let _e398 = strata;
            density = ((smoothstep(0f, _e389, _e390) * (0.78f + (0.42f * min((_e392 / 64f), 1f)))) * (1f + (0.22f * _e398)));
            let _e402 = transmission;
            let _e403 = stepStops;
            let _e405 = density;
            nextT = (_e402 * exp2((-(_e403) * _e405)));
            let _e409 = lightA;
            let _e410 = pos;
            da = (_e409 - _e410);
            let _e412 = lightB;
            let _e413 = pos;
            db = (_e412 - _e413);
            let _e415 = da;
            let _e416 = da;
            fallA = (16384f / (16384f + dot(_e415, _e416)));
            let _e420 = db;
            let _e421 = db;
            fallB = (16384f / (16384f + dot(_e420, _e421)));
            let _e426 = p_1[3u];
            let _e427 = fallA;
            let _e429 = direction;
            let _e430 = da;
            let _e433 = fallA;
            let _e440 = q_2[3u];
            let _e441 = fallB;
            let _e443 = direction;
            let _e444 = db;
            let _e447 = fallB;
            direct = (((_e426 * _e427) * (1f + (((0.65f * dot(_e429, _e430)) * sqrt(_e433)) / 128f))) + ((_e440 * _e441) * (1f + (((0.65f * dot(_e443, _e444)) * sqrt(_e447)) / 128f))));
            let _e455 = p_1[3u];
            let _e457 = q_2[3u];
            let _e461 = direct;
            source = ((1f - (0.12f * max(_e455, _e457))) + (1.1f * _e461));
            let _e464 = transmission;
            let _e465 = nextT;
            let _e467 = source;
            let _e469 = scatter;
            scatter = (_e469 + ((_e464 - _e465) * _e467));
            let _e471 = (*lamp);
            let _e473 = pos;
            toLamp = (_e471.xyz - _e473);
            let _e475 = toLamp;
            let _e476 = toLamp;
            d2_ = dot(_e475, _e476);
            let _e479 = (*lamp)[3u];
            let _e480 = (_e479 > 0f);
            phi_1275_ = _e480;
            if _e480 {
                let _e481 = d2_;
                let _e483 = (*lamp)[3u];
                let _e485 = (*lamp)[3u];
                phi_1275_ = (_e481 < (_e483 * _e485));
            }
            let _e489 = phi_1275_;
            if _e489 {
                let _e490 = pos;
                let _e491 = gridLo;
                let _e493 = gridScale;
                uv_2 = clamp((((_e490 - _e491) * _e493) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e497 = uv_2;
                cell = min(floor(_e497), vec3<f32>(6f, 6f, 1f));
                let _e500 = uv_2;
                let _e501 = cell;
                w = (_e500 - _e501);
                let _e504 = cell[0u];
                x_1 = i32(_e504);
                let _e506 = x_1;
                if (_e506 < 4i) {
                    let _e508 = x_1;
                    let _e511 = (*maskA)[(_e508 & 3i)];
                    local_4 = _e511;
                } else {
                    let _e512 = x_1;
                    let _e515 = (*maskB)[(_e512 & 3i)];
                    local_4 = _e515;
                }
                let _e516 = local_4;
                a0_ = _e516;
                let _e517 = x_1;
                if (_e517 < 3i) {
                    let _e519 = x_1;
                    let _e523 = (*maskA)[((_e519 + 1i) & 3i)];
                    local_5 = _e523;
                } else {
                    let _e524 = x_1;
                    let _e528 = (*maskB)[((_e524 + 1i) & 3i)];
                    local_5 = _e528;
                }
                let _e529 = local_5;
                a1_ = _e529;
                let _e530 = a0_;
                let _e531 = a1_;
                let _e532 = a0_;
                let _e533 = a1_;
                let _e536 = cell[1u];
                let _e539 = cell[2u];
                packedBits = ((vec4<f32>(_e530, _e531, _e532, _e533) * exp2((-(_e536) - (8f * _e539)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e545 = packedBits;
                bits_1 = floor(_e545);
                let _e547 = bits_1;
                shifted = floor((_e547 * 0.5f));
                let _e550 = bits_1;
                let _e551 = shifted;
                let _e554 = shifted;
                let _e555 = shifted;
                let _e561 = w[1u];
                vis = mix((_e550 - (_e551 * 2f)), (_e554 - (floor((_e555 * 0.5f)) * 2f)), vec4(_e561));
                let _e564 = vis;
                let _e566 = vis;
                let _e569 = w[0u];
                slices = mix(_e564.xz, _e566.yw, vec2(_e569));
                let _e573 = slices[0u];
                let _e575 = slices[1u];
                let _e577 = w[2u];
                visibility = mix(_e573, _e575, _e577);
                let _e579 = d2_;
                let _e581 = (*lamp)[3u];
                let _e583 = (*lamp)[3u];
                radial_1 = (1f - (_e579 / (_e581 * _e583)));
                let _e587 = direction;
                let _e588 = toLamp;
                let _e590 = d2_;
                mu = (dot(_e587, _e588) / sqrt((_e590 + 64f)));
                let _e594 = mu;
                denom = (1.2025f - (0.9f * _e594));
                let _e597 = denom;
                let _e598 = denom;
                phase = (0.7975f / (_e597 * sqrt(_e598)));
                let _e602 = transmission;
                let _e603 = nextT;
                let _e605 = visibility;
                let _e607 = radial_1;
                let _e609 = radial_1;
                let _e611 = phase;
                let _e613 = shaft;
                shaft = (_e613 + (((((_e602 - _e603) * _e605) * _e607) * _e609) * _e611));
            }
            let _e615 = nextT;
            transmission = _e615;
            continue;
        } else {
            break;
        }
        continuing {
            let _e616 = i;
            i = (_e616 + 1i);
        }
    }
    let _e618 = transmission;
    let _e619 = scatter;
    let _e620 = shaft;
    return vec3<f32>(_e618, _e619, _e620);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_38: vec3<f32>;
    var param_39: vec3<f32>;
    var param_40: vec4<f32>;
    var param_41: vec4<f32>;
    var param_42: f32;
    var param_43: vec4<f32>;
    var param_44: vec4<f32>;
    var param_45: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_46: u32;
    var param_47: vec2<f32>;
    var param_48: i32;
    var param_49: f32;
    var param_50: f32;
    var param_51: vec2<f32>;
    var param_52: f32;
    var param_53: f32;
    var param_54: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var scale_2: f32;
    var local_6: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_55: f32;
    var param_56: vec3<f32>;
    var param_57: vec3<f32>;
    var param_58: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_59: vec3<f32>;
    var param_60: f32;
    var param_61: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local_7: vec3<f32>;
    var local_8: vec3<f32>;

    let _e197 = unnamed.fogEyeT[3u];
    if (_e197 > 0f) {
        let _e199 = fog_tex_coord_1;
        let _e201 = unnamed.fogEyeT;
        let _e205 = unnamed.fogEyeT;
        param_38 = _e205.xyz;
        param_39 = (_e199 - _e201.xyz);
        let _e208 = unnamed.fogDistanceVector;
        param_40 = _e208;
        let _e210 = unnamed.fogDepthVector;
        param_41 = _e210;
        let _e213 = unnamed.fogEyeT[3u];
        param_42 = _e213;
        param_43 = vec4<f32>(0f, 0f, 0f, 0f);
        param_44 = vec4<f32>(0f, 0f, 0f, 0f);
        param_45 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e214 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_38), (&param_39), (&param_40), (&param_41), (&param_42), (&param_43), (&param_44), (&param_45));
        transfer = _e214;
        let _e216 = transfer[0u];
        opacity = (1f - _e216);
        let _e219 = transfer[1u];
        let _e220 = opacity;
        let _e223 = vec3((_e219 / max(_e220, 0.000001f)));
        let _e224 = opacity;
        fog = vec4<f32>(_e223.x, _e223.y, _e223.z, _e224);
    } else {
        let _e232 = unnamed.packed_indices[0i][1u];
        let _e238 = unnamed.packed_indices[0i][1u];
        let _e243 = fog_tex_coord_1;
        let _e245 = textureSample(wired_bindless_images[(_e232 & 4095u)], wired_bindless_samplers[((_e238 >> bitcast<u32>(12i)) & 255u)], _e243.xy);
        fog = _e245;
    }
    let _e246 = frag_tex_coord_1;
    parallax_tc = _e246;
    let _e247 = N_1;
    Np = _e247;
    param_46 = 0u;
    let _e248 = parallax_tc;
    param_47 = _e248;
    param_48 = 0i;
    let _e249 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_46), (&param_47), (&param_48));
    base = _e249;
    if override_type_10_ {
        if override_type_10_1 {
            let _e251 = base[3u];
            base[3u] = select(0f, 1f, (_e251 > 0f));
        } else {
            if override_type_10_2 {
                let _e256 = base[3u];
                param_49 = alpha_test_value;
                param_50 = (1f - _e256);
                let _e258 = frag_tex_coord_1;
                param_51 = _e258;
                let _e259 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_49), (&param_50), (&param_51));
                base[3u] = _e259;
            } else {
                if override_type_10_3 {
                    param_52 = alpha_test_value;
                    let _e262 = base[3u];
                    param_53 = _e262;
                    let _e263 = frag_tex_coord_1;
                    param_54 = _e263;
                    let _e264 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_52), (&param_53), (&param_54));
                    base[3u] = _e264;
                }
            }
        }
    } else {
        if override_type_10_4 {
            let _e267 = base[3u];
            if (_e267 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_10_5 {
                let _e270 = base[3u];
                if (_e270 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_10_6 {
                    let _e273 = base[3u];
                    if (_e273 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e276 = unnamed.lightColor;
    lightColorRadius = _e276;
    let _e279 = unnamed.lightVector[3u];
    if (_e279 < 0f) {
        local_6 = 0f;
    } else {
        let _e281 = L_1;
        let _e285 = unnamed.lightVector;
        let _e290 = unnamed.lightVector[3u];
        local_6 = clamp((dot(-(_e281.xyz), _e285.xyz) * _e290), 0f, 1f);
    }
    let _e293 = local_6;
    scale_2 = _e293;
    let _e295 = unnamed.lightVector;
    let _e296 = scale_2;
    let _e298 = L_1;
    LL = ((_e295 * _e296) + _e298);
    let _e300 = LL;
    nL = normalize(_e300.xyz);
    let _e303 = V_1;
    nV = normalize(_e303.xyz);
    let _e306 = LL;
    let _e308 = LL;
    let _e312 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e306.xyz, _e308.xyz) * _e312));
    let _e315 = intensFactor;
    if (_e315 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e319 = unnamed.lightVector[3u];
    if (_e319 < 0f) {
        let _e321 = intensFactor;
        let _e325 = unnamed.lightVector[3u];
        param_55 = _e325;
        let _e327 = unnamed.lightVector;
        param_56 = _e327.xyz;
        let _e329 = nL;
        param_57 = _e329;
        param_58 = (1f - _e321);
        let _e330 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_55), (&param_56), (&param_57), (&param_58));
        weights = _e330;
        let _e332 = weights[0u];
        intensFactor = _e332;
        let _e334 = weights[1u];
        spill = _e334;
    }
    let _e335 = lightColorRadius;
    let _e337 = intensFactor;
    intens = (_e335.xyz * _e337);
    dbgCascade = 0i;
    let _e339 = shadowData_1;
    param_59 = _e339.xyz;
    let _e342 = shadowData_1[3u];
    param_60 = _e342;
    let _e343 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_59), (&param_60), (&param_61));
    let _e344 = param_61;
    dbgCascade = _e344;
    let _e345 = intens;
    intens = (_e345 * _e343);
    let _e347 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e347;
    let _e348 = wired_advanced_fog_enabled_u0028_();
    if !(_e348) {
        let _e351 = fog[3u];
        fogAmount = _e351;
    }
    let _e352 = fogAmount;
    let _e354 = base;
    let _e356 = (_e354.xyz * (1f - _e352));
    base[0u] = _e356.x;
    base[1u] = _e356.y;
    base[2u] = _e356.z;
    let _e363 = Np;
    let _e364 = nL;
    diffuse = dot(_e363, _e364);
    let _e366 = Np;
    let _e367 = nL;
    let _e368 = nV;
    specFactor = dot(_e366, normalize((_e367 + _e368)));
    if override_type_10_7 {
        let _e372 = diffuse;
        let _e373 = Np;
        let _e374 = nV;
        if ((_e372 * dot(_e373, _e374)) <= 0f) {
            discard;
        }
        let _e378 = diffuse;
        diffuse = abs(_e378);
        let _e380 = specFactor;
        specFactor = abs(_e380);
    } else {
        let _e382 = diffuse;
        diffuse = max(_e382, 0f);
        let _e384 = specFactor;
        specFactor = max(_e384, 0f);
    }
    let _e386 = specFactor;
    let _e390 = base;
    spec = ((vec4((pow(_e386, 10f) * 0.25f)) * _e390) * 0.8f);
    let _e393 = base;
    let _e394 = diffuse;
    let _e397 = spec;
    let _e399 = intens;
    out_color = (((_e393 * vec4(_e394)) + _e397) * vec4<f32>(_e399.x, _e399.y, _e399.z, 1f));
    let _e405 = base;
    let _e407 = lightColorRadius;
    let _e410 = spill;
    let _e412 = out_color;
    let _e414 = (_e412.xyz + ((_e405.xyz * _e407.xyz) * _e410));
    out_color[0u] = _e414.x;
    out_color[1u] = _e414.y;
    out_color[2u] = _e414.z;
    let _e423 = unnamed.eyePos[3u];
    if (_e423 > 0.5f) {
        let _e425 = dbgCascade;
        if (_e425 == 0i) {
            local_7 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e427 = dbgCascade;
            if (_e427 == 1i) {
                local_8 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e429 = dbgCascade;
                local_8 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e429 == 2i)));
            }
            let _e433 = local_8;
            local_7 = _e433;
        }
        let _e434 = local_7;
        tint = _e434;
        let _e435 = tint;
        let _e436 = out_color;
        let _e438 = (_e436.xyz * _e435);
        out_color[0u] = _e438.x;
        out_color[1u] = _e438.y;
        out_color[2u] = _e438.z;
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
