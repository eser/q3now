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

    let _e151 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e151 + 0.5f));
    let _e156 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e158 = fogType;
    let _e161 = fogType;
    return (((_e156 > 0.5f) && (_e158 >= 1i)) && (_e161 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e151 = wired_advanced_fog_enabled_u0028_();
    if !(_e151) {
        return 0f;
    }
    let _e154 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e154, 0.000001f));
    let _e159 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e159 + 0.5f));
    let _e162 = fogType_1;
    if (_e162 == 1i) {
        let _e166 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e166 <= 0f) {
            return 0f;
        }
        let _e168 = viewDepth;
        let _e171 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e168 / _e171), 0f, 1f);
    }
    let _e176 = unnamed.advancedFogColorDensity[3u];
    let _e178 = viewDepth;
    opticalDepth = (max(_e176, 0f) * _e178);
    let _e180 = fogType_1;
    if (_e180 == 2i) {
        let _e182 = opticalDepth;
        return clamp((1f - exp(-(_e182))), 0f, 1f);
    }
    let _e187 = opticalDepth;
    let _e188 = opticalDepth;
    return clamp((1f - exp(-((_e187 * _e188)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e155 = (*worldDepth);
    let _e156 = (*receiver);
    let _e157 = (*bias);
    world = select(1f, 0.88f, (_e155 < (_e156 - _e157)));
    let _e161 = world;
    let _e162 = (*shell);
    let _e163 = world;
    filtered = (_e161 + ((_e162 - _e163) * 0.35f));
    let _e167 = (*opaque);
    let _e168 = filtered;
    let _e170 = (*opaque);
    let _e171 = filtered;
    return select(_e171, _e170, (_e167 < _e168));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_126_: bool;

    let _e155 = (*receiver_1);
    let _e156 = (*bias_1);
    z = (_e155 - _e156);
    let _e158 = (*worldDepth_1);
    let _e159 = z;
    world_1 = select(1f, 0.88f, (_e158 < _e159));
    let _e162 = (*modelDepth);
    let _e163 = z;
    let _e164 = (_e162 >= _e163);
    phi_126_ = _e164;
    if !(_e164) {
        let _e166 = (*worldDepth_1);
        let _e167 = (*modelDepth);
        let _e169 = (*worldDepth_1);
        let _e170 = z;
        phi_126_ = ((_e166 > _e167) && (_e169 < _e170));
    }
    let _e174 = phi_126_;
    if _e174 {
        let _e175 = world_1;
        return _e175;
    }
    let _e176 = (*receiver_1);
    let _e177 = (*modelDepth);
    gap = ((_e176 - _e177) * 8192f);
    let _e180 = world_1;
    let _e181 = gap;
    return (_e180 * (0.48f + (0.52f * smoothstep(80f, 112f, _e181))));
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

    let _e184 = (*receiver_2);
    let _e185 = (*bias_2);
    z_1 = (_e184 - _e185);
    let _e187 = (*d00_);
    let _e188 = z_1;
    let _e190 = (*d10_);
    let _e191 = z_1;
    let _e194 = (*d01_);
    let _e195 = z_1;
    let _e198 = (*d11_);
    let _e199 = z_1;
    if ((((_e187 >= _e188) && (_e190 >= _e191)) && (_e194 >= _e195)) && (_e198 >= _e199)) {
        let _e202 = (*worldDepth_2);
        let _e203 = z_1;
        return select(1f, 0.88f, (_e202 < _e203));
    }
    let _e206 = (*worldDepth_2);
    param = _e206;
    let _e207 = (*d00_);
    param_1 = _e207;
    let _e208 = (*receiver_2);
    param_2 = _e208;
    let _e209 = (*bias_2);
    param_3 = _e209;
    let _e210 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e210;
    let _e211 = (*worldDepth_2);
    param_4 = _e211;
    let _e212 = (*d10_);
    param_5 = _e212;
    let _e213 = (*receiver_2);
    param_6 = _e213;
    let _e214 = (*bias_2);
    param_7 = _e214;
    let _e215 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e215;
    let _e216 = (*worldDepth_2);
    param_8 = _e216;
    let _e217 = (*d01_);
    param_9 = _e217;
    let _e218 = (*receiver_2);
    param_10 = _e218;
    let _e219 = (*bias_2);
    param_11 = _e219;
    let _e220 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e220;
    let _e221 = (*worldDepth_2);
    param_12 = _e221;
    let _e222 = (*d11_);
    param_13 = _e222;
    let _e223 = (*receiver_2);
    param_14 = _e223;
    let _e224 = (*bias_2);
    param_15 = _e224;
    let _e225 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e225;
    let _e226 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e226);
    let _e228 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e228);
    let _e230 = a;
    let _e231 = b;
    let _e232 = a;
    let _e234 = (*x);
    row0_ = (_e230 + ((_e231 - _e232) * _e234));
    let _e237 = c;
    let _e238 = d;
    let _e239 = c;
    let _e241 = (*x);
    row1_ = (_e237 + ((_e238 - _e239) * _e241));
    let _e244 = row0_;
    let _e245 = row1_;
    let _e246 = row0_;
    let _e248 = (*y);
    mean = (_e244 + ((_e245 - _e246) * _e248));
    let _e251 = a;
    let _e252 = a;
    let _e254 = b;
    let _e255 = b;
    let _e257 = a;
    let _e258 = a;
    let _e261 = (*x);
    sq0_ = ((_e251 * _e252) + (((_e254 * _e255) - (_e257 * _e258)) * _e261));
    let _e264 = c;
    let _e265 = c;
    let _e267 = d;
    let _e268 = d;
    let _e270 = c;
    let _e271 = c;
    let _e274 = (*x);
    sq1_ = ((_e264 * _e265) + (((_e267 * _e268) - (_e270 * _e271)) * _e274));
    let _e277 = sq0_;
    let _e278 = sq1_;
    let _e279 = sq0_;
    let _e281 = (*y);
    let _e284 = mean;
    let _e285 = mean;
    variance = ((_e277 + ((_e278 - _e279) * _e281)) - (_e284 * _e285));
    let _e288 = mean;
    let _e289 = variance;
    return (_e288 - (1.75f * _e289));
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

    let _e162 = (*q);
    let _e168 = textureLoad(shadowMap, vec2<i32>(_e162.x, _e162.y), i32(_e162.z), 0i);
    let _e169 = (*q);
    let _e170 = (_e169 + vec3<i32>(1i, 0i, 0i));
    let _e176 = textureLoad(shadowMap, vec2<i32>(_e170.x, _e170.y), i32(_e170.z), 0i);
    let _e177 = (*q);
    let _e178 = (_e177 + vec3<i32>(0i, 1i, 0i));
    let _e184 = textureLoad(shadowMap, vec2<i32>(_e178.x, _e178.y), i32(_e178.z), 0i);
    let _e185 = (*q);
    let _e186 = (_e185 + vec3<i32>(1i, 1i, 0i));
    let _e192 = textureLoad(shadowMap, vec2<i32>(_e186.x, _e186.y), i32(_e186.z), 0i);
    let _e193 = (*world_2);
    param_16 = _e193;
    param_17 = _e168.x;
    param_18 = _e176.x;
    param_19 = _e184.x;
    param_20 = _e192.x;
    let _e199 = (*f)[0u];
    param_21 = _e199;
    let _e201 = (*f)[1u];
    param_22 = _e201;
    let _e202 = (*z_2);
    param_23 = _e202;
    let _e203 = (*bias_3);
    param_24 = _e203;
    let _e204 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e204;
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
    var phi_419_: bool;
    var phi_426_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e176 = c_1;
        if (_e176 < 3i) {
            let _e178 = c_1;
            let _e181 = unnamed.cascadeMVP[_e178];
            let _e182 = (*worldPos);
            p = (_e181 * vec4<f32>(_e182.x, _e182.y, _e182.z, 1f)).xyz;
            let _e190 = p[0u];
            let _e193 = p[1u];
            let _e196 = (max(abs(_e190), abs(_e193)) >= 0.99f);
            phi_419_ = _e196;
            if !(_e196) {
                let _e199 = p[2u];
                phi_419_ = (_e199 <= 0f);
            }
            let _e202 = phi_419_;
            phi_426_ = _e202;
            if !(_e202) {
                let _e205 = p[2u];
                phi_426_ = (_e205 >= 1f);
            }
            let _e208 = phi_426_;
            if _e208 {
                continue;
            }
            let _e209 = c_1;
            (*outCascade) = _e209;
            let _e210 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e210).y;
            let _e213 = p;
            let _e217 = edge;
            texel = ((_e213.xy + vec2(1f)) * (0.5f * f32(_e217)));
            let _e221 = texel;
            let _e222 = vec2<i32>(_e221);
            let _e223 = c_1;
            let _e226 = vec3<i32>(_e222.x, _e222.y, _e223);
            let _e232 = textureLoad(shadowMap, vec2<i32>(_e226.x, _e226.y), i32(_e226.z), 0i);
            world_3 = _e232.x;
            let _e234 = texel;
            let _e237 = vec2<i32>((_e234 - vec2(0.5f)));
            let _e238 = c_1;
            let _e242 = edge;
            q_1 = (vec3<i32>(_e237.x, _e237.y, _e238) + vec3<i32>(_e242, 0i, 0i));
            let _e245 = texel;
            f_1 = fract((_e245 - vec2(0.5f)));
            let _e249 = c_1;
            let _e250 = c_1;
            bias_4 = ((1.5f + (f32((_e249 * _e250)) * 2f)) / 8192f);
            let _e256 = q_1;
            param_25 = _e256;
            let _e257 = f_1;
            param_26 = _e257;
            let _e258 = world_3;
            param_27 = _e258;
            let _e260 = p[2u];
            param_28 = _e260;
            let _e261 = bias_4;
            param_29 = _e261;
            let _e262 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e262;
            let _e265 = unnamed.cascadeSplits[3u];
            if (_e265 <= 0f) {
                let _e267 = opaque_1;
                return _e267;
            }
            let _e268 = q_1;
            let _e269 = edge;
            param_30 = (_e268 + vec3<i32>(_e269, 0i, 0i));
            let _e272 = f_1;
            param_31 = _e272;
            let _e273 = world_3;
            param_32 = _e273;
            let _e275 = p[2u];
            param_33 = _e275;
            let _e276 = bias_4;
            param_34 = _e276;
            let _e277 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e277;
            let _e278 = opaque_1;
            param_35 = _e278;
            let _e279 = shell_1;
            param_36 = _e279;
            let _e280 = world_3;
            param_37 = _e280;
            let _e282 = p[2u];
            param_38 = _e282;
            let _e283 = bias_4;
            param_39 = _e283;
            let _e284 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e284;
        } else {
            break;
        }
        continuing {
            let _e285 = c_1;
            c_1 = (_e285 + 1i);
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

    let _e171 = (*tag);
    bits = (u32(-(_e171)) - 1u);
    let _e175 = bits;
    inner = (f32((_e175 & 63u)) / 63f);
    let _e179 = bits;
    outer = (f32(((_e179 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e185 = bits;
    fill = (f32(((_e185 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e191 = bits;
    curve = ((_e191 >> bitcast<u32>(16u)) & 3u);
    let _e195 = bits;
    cookie = ((_e195 >> bitcast<u32>(18u)) & 3u);
    let _e199 = bits;
    bounce = (f32(((_e199 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e205 = (*toLight);
    let _e207 = (*axis);
    cosine = dot(-(_e205), _e207);
    let _e209 = outer;
    let _e210 = inner;
    let _e211 = cosine;
    cone = smoothstep(_e209, _e210, _e211);
    let _e213 = cookie;
    let _e215 = cone;
    if ((_e213 != 0u) && (_e215 > 0f)) {
        let _e219 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e219) < 0.99f)));
        let _e224 = up;
        let _e225 = (*axis);
        right = normalize(cross(_e224, _e225));
        let _e228 = (*toLight);
        let _e229 = right;
        let _e231 = (*toLight);
        let _e232 = (*axis);
        let _e233 = right;
        let _e237 = cosine;
        uv = (vec2<f32>(dot(_e228, _e229), dot(_e231, cross(_e232, _e233))) / vec2(max(_e237, 0.05f)));
        let _e241 = cookie;
        if (_e241 == 1u) {
            let _e244 = uv[0u];
            let _e247 = uv[1u];
            local = min(abs(_e244), abs(_e247));
        } else {
            let _e250 = cookie;
            if (_e250 == 2u) {
                let _e252 = uv;
                let _e253 = uv;
                local_1 = abs((dot(_e252, _e253) - 0.24f));
            } else {
                let _e258 = uv[0u];
                local_1 = abs((abs(_e258) - 0.32f));
            }
            let _e262 = local_1;
            local = _e262;
        }
        let _e263 = local;
        pattern = _e263;
        let _e264 = pattern;
        let _e268 = cone;
        cone = (_e268 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e264))));
    }
    let _e270 = (*distance2_);
    edge_1 = max((1f - _e270), 0f);
    let _e273 = curve;
    if (_e273 == 0u) {
        let _e275 = edge_1;
        local_2 = _e275;
    } else {
        let _e276 = curve;
        if (_e276 == 1u) {
            let _e278 = edge_1;
            let _e279 = edge_1;
            local_3 = (_e278 * _e279);
        } else {
            let _e281 = edge_1;
            let _e282 = edge_1;
            let _e284 = curve;
            let _e287 = (*distance2_);
            local_3 = ((_e281 * _e282) / (1f + (select(12f, 4f, (_e284 == 2u)) * _e287)));
        }
        let _e291 = local_3;
        local_2 = _e291;
    }
    let _e292 = local_2;
    radial = _e292;
    let _e293 = radial;
    let _e294 = fill;
    let _e295 = cone;
    let _e298 = bounce;
    let _e299 = edge_1;
    let _e301 = edge_1;
    return vec2<f32>((_e293 * mix(_e294, 1f, _e295)), ((_e298 * _e299) * _e301));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e160 = unnamed.packed_indices[0i][0u];
    let _e166 = unnamed.packed_indices[0i][0u];
    let _e171 = textureDimensions(wired_bindless_images[(_e160 & 4095u)], 0i);
    ts = vec2<i32>(_e171);
    let _e174 = (*tc)[0u];
    let _e176 = ts[0u];
    let _e179 = dpdx((_e174 * f32(_e176)));
    dx = max(abs(_e179), 0.001f);
    let _e183 = (*tc)[1u];
    let _e185 = ts[1u];
    let _e188 = dpdy((_e183 * f32(_e185)));
    dy = max(abs(_e188), 0.001f);
    let _e191 = dx;
    let _e192 = dy;
    dxy = max(_e191, _e192);
    let _e194 = dxy;
    scale = max((1f / _e194), 1f);
    let _e197 = (*threshold);
    let _e198 = (*alpha);
    let _e199 = (*threshold);
    let _e201 = scale;
    ac = (_e197 + ((_e198 - _e199) * _e201));
    let _e204 = ac;
    return _e204;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e152 = (*c_2);
    (*c_2) = max(_e152, vec3<f32>(0f, 0f, 0f));
    let _e154 = (*c_2);
    cutoff = (_e154 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e156 = (*c_2);
    lo = (_e156 / vec3(12.92f));
    let _e159 = (*c_2);
    hi = pow(((_e159 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e164 = hi;
    let _e165 = lo;
    let _e166 = cutoff;
    return mix(_e164, _e165, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e166));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_40: vec3<f32>;

    let _e153 = (*role);
    let _e155 = (*role);
    let _e160 = unnamed.packed_indices[(_e153 / 4u)][(_e155 % 4u)];
    let _e163 = (*role);
    let _e165 = (*role);
    let _e170 = unnamed.packed_indices[(_e163 / 4u)][(_e165 % 4u)];
    let _e175 = (*uv_1);
    let _e176 = textureSample(wired_bindless_images[(_e160 & 4095u)], wired_bindless_samplers[((_e170 >> bitcast<u32>(12i)) & 255u)], _e175);
    c_3 = _e176;
    let _e177 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e177))) != 0i) {
        let _e182 = c_3;
        return _e182;
    }
    let _e183 = c_3;
    param_40 = _e183.xyz;
    let _e185 = sRGBToLinear_u0028_vf3_u003b((&param_40));
    c_3[0u] = _e185.x;
    c_3[1u] = _e185.y;
    c_3[2u] = _e185.z;
    let _e192 = c_3;
    return _e192;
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
    var phi_1313_: bool;

    let _e216 = (*lower);
    lo_1 = _e216.xyz;
    let _e218 = (*upper);
    hi_1 = _e218.xyz;
    let _e220 = (*ray);
    let _e223 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e220)) / max(abs(_e223), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e227 = lo_1;
    let _e228 = (*eye);
    let _e230 = inv;
    a_1 = ((_e227 - _e228) * _e230);
    let _e232 = hi_1;
    let _e233 = (*eye);
    let _e235 = inv;
    b_1 = ((_e232 - _e233) * _e235);
    let _e237 = a_1;
    let _e238 = b_1;
    nearT = min(_e237, _e238);
    let _e240 = a_1;
    let _e241 = b_1;
    farT = max(_e240, _e241);
    let _e244 = nearT[0u];
    let _e246 = nearT[1u];
    let _e248 = nearT[2u];
    enter = max(0f, max(_e244, max(_e246, _e248)));
    let _e253 = farT[0u];
    let _e255 = farT[1u];
    let _e257 = farT[2u];
    leave = min(1f, min(_e253, min(_e255, _e257)));
    let _e261 = leave;
    let _e262 = enter;
    if (_e261 <= _e262) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e265 = (*lower)[3u];
    let _e267 = scale_1;
    p_1 = floor((vec4(_e265) / _e267));
    let _e271 = (*upper)[3u];
    let _e273 = scale_1;
    q_2 = floor((vec4(_e271) / _e273));
    let _e276 = p_1;
    let _e277 = p_1;
    p_1 = ((_e276 - (floor((_e277 / vec4(64f))) * 64f)) / vec4(63f));
    let _e285 = q_2;
    let _e286 = q_2;
    q_2 = ((_e285 - (floor((_e286 / vec4(64f))) * 64f)) / vec4(63f));
    let _e294 = hi_1;
    let _e295 = lo_1;
    extent = ((_e294 - _e295) + vec3<f32>(0f, 0f, 128f));
    let _e298 = lo_1;
    let _e299 = p_1;
    let _e301 = extent;
    lightA = (_e298 + (_e299.xyz * _e301));
    let _e304 = lo_1;
    let _e305 = q_2;
    let _e307 = extent;
    lightB = (_e304 + (_e305.xyz * _e307));
    let _e311 = hi_1[2u];
    let _e313 = lo_1[2u];
    edge_2 = max(0.001f, min(28f, ((_e311 - _e313) * 0.4f)));
    let _e318 = (*ray);
    distanceToSurface = max(length(_e318), 0.0001f);
    let _e321 = (*ray);
    let _e322 = distanceToSurface;
    direction = (_e321 / vec3(_e322));
    let _e325 = leave;
    let _e326 = enter;
    strideT = ((_e325 - _e326) * 0.25f);
    let _e329 = distanceToSurface;
    let _e330 = strideT;
    let _e332 = (*extinction);
    stepStops = ((_e329 * _e330) * _e332);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e334 = lo_1;
    let _e335 = (*lamp);
    let _e338 = (*lamp)[3u];
    gridLo = max(_e334, (_e335.xyz - vec3(_e338)));
    let _e342 = hi_1;
    let _e343 = (*lamp);
    let _e346 = (*lamp)[3u];
    gridHi = min(_e342, (_e343.xyz + vec3(_e346)));
    let _e350 = gridHi;
    let _e351 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e350 - _e351), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e355 = i;
        if (_e355 < 4i) {
            let _e357 = (*eye);
            let _e358 = (*ray);
            let _e359 = enter;
            let _e360 = i;
            let _e363 = strideT;
            pos = (_e357 + (_e358 * (_e359 + ((f32(_e360) + 0.5f) * _e363))));
            let _e369 = hi_1[2u];
            let _e371 = pos[2u];
            height = max((_e369 - _e371), 0f);
            let _e374 = pos;
            fold = sin(dot(_e374, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e377 = fold;
            let _e378 = pos;
            let _e380 = fold;
            strata = (_e377 * sin((dot(_e378, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e380)));
            let _e384 = height;
            let _e385 = strata;
            layer = max(0f, (_e384 * (1f + (0.32f * _e385))));
            let _e390 = edge_2;
            let _e391 = layer;
            let _e393 = height;
            let _e399 = strata;
            density = ((smoothstep(0f, _e390, _e391) * (0.78f + (0.42f * min((_e393 / 64f), 1f)))) * (1f + (0.22f * _e399)));
            let _e403 = transmission;
            let _e404 = stepStops;
            let _e406 = density;
            nextT = (_e403 * exp2((-(_e404) * _e406)));
            let _e410 = lightA;
            let _e411 = pos;
            da = (_e410 - _e411);
            let _e413 = lightB;
            let _e414 = pos;
            db = (_e413 - _e414);
            let _e416 = da;
            let _e417 = da;
            fallA = (16384f / (16384f + dot(_e416, _e417)));
            let _e421 = db;
            let _e422 = db;
            fallB = (16384f / (16384f + dot(_e421, _e422)));
            let _e427 = p_1[3u];
            let _e428 = fallA;
            let _e430 = direction;
            let _e431 = da;
            let _e434 = fallA;
            let _e441 = q_2[3u];
            let _e442 = fallB;
            let _e444 = direction;
            let _e445 = db;
            let _e448 = fallB;
            direct = (((_e427 * _e428) * (1f + (((0.65f * dot(_e430, _e431)) * sqrt(_e434)) / 128f))) + ((_e441 * _e442) * (1f + (((0.65f * dot(_e444, _e445)) * sqrt(_e448)) / 128f))));
            let _e456 = p_1[3u];
            let _e458 = q_2[3u];
            let _e462 = direct;
            source = ((1f - (0.12f * max(_e456, _e458))) + (1.1f * _e462));
            let _e465 = transmission;
            let _e466 = nextT;
            let _e468 = source;
            let _e470 = scatter;
            scatter = (_e470 + ((_e465 - _e466) * _e468));
            let _e472 = (*lamp);
            let _e474 = pos;
            toLamp = (_e472.xyz - _e474);
            let _e476 = toLamp;
            let _e477 = toLamp;
            d2_ = dot(_e476, _e477);
            let _e480 = (*lamp)[3u];
            let _e481 = (_e480 > 0f);
            phi_1313_ = _e481;
            if _e481 {
                let _e482 = d2_;
                let _e484 = (*lamp)[3u];
                let _e486 = (*lamp)[3u];
                phi_1313_ = (_e482 < (_e484 * _e486));
            }
            let _e490 = phi_1313_;
            if _e490 {
                let _e491 = pos;
                let _e492 = gridLo;
                let _e494 = gridScale;
                uv_2 = clamp((((_e491 - _e492) * _e494) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e498 = uv_2;
                cell = min(floor(_e498), vec3<f32>(6f, 6f, 1f));
                let _e501 = uv_2;
                let _e502 = cell;
                w = (_e501 - _e502);
                let _e505 = cell[0u];
                x_1 = i32(_e505);
                let _e507 = x_1;
                if (_e507 < 4i) {
                    let _e509 = x_1;
                    let _e512 = (*maskA)[(_e509 & 3i)];
                    local_4 = _e512;
                } else {
                    let _e513 = x_1;
                    let _e516 = (*maskB)[(_e513 & 3i)];
                    local_4 = _e516;
                }
                let _e517 = local_4;
                a0_ = _e517;
                let _e518 = x_1;
                if (_e518 < 3i) {
                    let _e520 = x_1;
                    let _e524 = (*maskA)[((_e520 + 1i) & 3i)];
                    local_5 = _e524;
                } else {
                    let _e525 = x_1;
                    let _e529 = (*maskB)[((_e525 + 1i) & 3i)];
                    local_5 = _e529;
                }
                let _e530 = local_5;
                a1_ = _e530;
                let _e531 = a0_;
                let _e532 = a1_;
                let _e533 = a0_;
                let _e534 = a1_;
                let _e537 = cell[1u];
                let _e540 = cell[2u];
                packedBits = ((vec4<f32>(_e531, _e532, _e533, _e534) * exp2((-(_e537) - (8f * _e540)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e546 = packedBits;
                bits_1 = floor(_e546);
                let _e548 = bits_1;
                shifted = floor((_e548 * 0.5f));
                let _e551 = bits_1;
                let _e552 = shifted;
                let _e555 = shifted;
                let _e556 = shifted;
                let _e562 = w[1u];
                vis = mix((_e551 - (_e552 * 2f)), (_e555 - (floor((_e556 * 0.5f)) * 2f)), vec4(_e562));
                let _e565 = vis;
                let _e567 = vis;
                let _e570 = w[0u];
                slices = mix(_e565.xz, _e567.yw, vec2(_e570));
                let _e574 = slices[0u];
                let _e576 = slices[1u];
                let _e578 = w[2u];
                visibility = mix(_e574, _e576, _e578);
                let _e580 = d2_;
                let _e582 = (*lamp)[3u];
                let _e584 = (*lamp)[3u];
                radial_1 = (1f - (_e580 / (_e582 * _e584)));
                let _e588 = direction;
                let _e589 = toLamp;
                let _e591 = d2_;
                mu = (dot(_e588, _e589) / sqrt((_e591 + 64f)));
                let _e595 = mu;
                denom = (1.2025f - (0.9f * _e595));
                let _e598 = denom;
                let _e599 = denom;
                phase = (0.7975f / (_e598 * sqrt(_e599)));
                let _e603 = transmission;
                let _e604 = nextT;
                let _e606 = visibility;
                let _e608 = radial_1;
                let _e610 = radial_1;
                let _e612 = phase;
                let _e614 = shaft;
                shaft = (_e614 + (((((_e603 - _e604) * _e606) * _e608) * _e610) * _e612));
            }
            let _e616 = nextT;
            transmission = _e616;
            continue;
        } else {
            break;
        }
        continuing {
            let _e617 = i;
            i = (_e617 + 1i);
        }
    }
    let _e619 = transmission;
    let _e620 = scatter;
    let _e621 = shaft;
    return vec3<f32>(_e619, _e620, _e621);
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
    var scale_2: f32;
    var local_6: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_58: f32;
    var param_59: vec3<f32>;
    var param_60: vec3<f32>;
    var param_61: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_62: vec3<f32>;
    var param_63: f32;
    var param_64: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local_7: vec3<f32>;
    var local_8: vec3<f32>;

    let _e198 = unnamed.fogEyeT[3u];
    if (_e198 > 0f) {
        let _e200 = fog_tex_coord_1;
        let _e202 = unnamed.fogEyeT;
        let _e206 = unnamed.fogEyeT;
        param_41 = _e206.xyz;
        param_42 = (_e200 - _e202.xyz);
        let _e209 = unnamed.fogDistanceVector;
        param_43 = _e209;
        let _e211 = unnamed.fogDepthVector;
        param_44 = _e211;
        let _e214 = unnamed.fogEyeT[3u];
        param_45 = _e214;
        param_46 = vec4<f32>(0f, 0f, 0f, 0f);
        param_47 = vec4<f32>(0f, 0f, 0f, 0f);
        param_48 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e215 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_41), (&param_42), (&param_43), (&param_44), (&param_45), (&param_46), (&param_47), (&param_48));
        transfer = _e215;
        let _e217 = transfer[0u];
        opacity = (1f - _e217);
        let _e220 = transfer[1u];
        let _e221 = opacity;
        let _e224 = vec3((_e220 / max(_e221, 0.000001f)));
        let _e225 = opacity;
        fog = vec4<f32>(_e224.x, _e224.y, _e224.z, _e225);
    } else {
        let _e233 = unnamed.packed_indices[0i][1u];
        let _e239 = unnamed.packed_indices[0i][1u];
        let _e244 = fog_tex_coord_1;
        let _e246 = textureSample(wired_bindless_images[(_e233 & 4095u)], wired_bindless_samplers[((_e239 >> bitcast<u32>(12i)) & 255u)], _e244.xy);
        fog = _e246;
    }
    let _e247 = frag_tex_coord_1;
    parallax_tc = _e247;
    let _e248 = N_1;
    Np = _e248;
    param_49 = 0u;
    let _e249 = parallax_tc;
    param_50 = _e249;
    param_51 = 0i;
    let _e250 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_49), (&param_50), (&param_51));
    base = _e250;
    if override_type_10_ {
        if override_type_10_1 {
            let _e252 = base[3u];
            base[3u] = select(0f, 1f, (_e252 > 0f));
        } else {
            if override_type_10_2 {
                let _e257 = base[3u];
                param_52 = alpha_test_value;
                param_53 = (1f - _e257);
                let _e259 = frag_tex_coord_1;
                param_54 = _e259;
                let _e260 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_52), (&param_53), (&param_54));
                base[3u] = _e260;
            } else {
                if override_type_10_3 {
                    param_55 = alpha_test_value;
                    let _e263 = base[3u];
                    param_56 = _e263;
                    let _e264 = frag_tex_coord_1;
                    param_57 = _e264;
                    let _e265 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_55), (&param_56), (&param_57));
                    base[3u] = _e265;
                }
            }
        }
    } else {
        if override_type_10_4 {
            let _e268 = base[3u];
            if (_e268 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_10_5 {
                let _e271 = base[3u];
                if (_e271 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_10_6 {
                    let _e274 = base[3u];
                    if (_e274 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e277 = unnamed.lightColor;
    lightColorRadius = _e277;
    let _e280 = unnamed.lightVector[3u];
    if (_e280 < 0f) {
        local_6 = 0f;
    } else {
        let _e282 = L_1;
        let _e286 = unnamed.lightVector;
        let _e291 = unnamed.lightVector[3u];
        local_6 = clamp((dot(-(_e282.xyz), _e286.xyz) * _e291), 0f, 1f);
    }
    let _e294 = local_6;
    scale_2 = _e294;
    let _e296 = unnamed.lightVector;
    let _e297 = scale_2;
    let _e299 = L_1;
    LL = ((_e296 * _e297) + _e299);
    let _e301 = LL;
    nL = normalize(_e301.xyz);
    let _e304 = V_1;
    nV = normalize(_e304.xyz);
    let _e307 = LL;
    let _e309 = LL;
    let _e313 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e307.xyz, _e309.xyz) * _e313));
    let _e316 = intensFactor;
    if (_e316 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e320 = unnamed.lightVector[3u];
    if (_e320 < 0f) {
        let _e322 = intensFactor;
        let _e326 = unnamed.lightVector[3u];
        param_58 = _e326;
        let _e328 = unnamed.lightVector;
        param_59 = _e328.xyz;
        let _e330 = nL;
        param_60 = _e330;
        param_61 = (1f - _e322);
        let _e331 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_58), (&param_59), (&param_60), (&param_61));
        weights = _e331;
        let _e333 = weights[0u];
        intensFactor = _e333;
        let _e335 = weights[1u];
        spill = _e335;
    }
    let _e336 = lightColorRadius;
    let _e338 = intensFactor;
    intens = (_e336.xyz * _e338);
    dbgCascade = 0i;
    let _e340 = shadowData_1;
    param_62 = _e340.xyz;
    let _e343 = shadowData_1[3u];
    param_63 = _e343;
    let _e344 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_62), (&param_63), (&param_64));
    let _e345 = param_64;
    dbgCascade = _e345;
    let _e346 = intens;
    intens = (_e346 * _e344);
    let _e348 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e348;
    let _e349 = wired_advanced_fog_enabled_u0028_();
    if !(_e349) {
        let _e352 = fog[3u];
        fogAmount = _e352;
    }
    let _e353 = fogAmount;
    let _e355 = base;
    let _e357 = (_e355.xyz * (1f - _e353));
    base[0u] = _e357.x;
    base[1u] = _e357.y;
    base[2u] = _e357.z;
    let _e364 = Np;
    let _e365 = nL;
    diffuse = dot(_e364, _e365);
    let _e367 = Np;
    let _e368 = nL;
    let _e369 = nV;
    specFactor = dot(_e367, normalize((_e368 + _e369)));
    if override_type_10_7 {
        let _e373 = diffuse;
        let _e374 = Np;
        let _e375 = nV;
        if ((_e373 * dot(_e374, _e375)) <= 0f) {
            discard;
        }
        let _e379 = diffuse;
        diffuse = abs(_e379);
        let _e381 = specFactor;
        specFactor = abs(_e381);
    } else {
        let _e383 = diffuse;
        diffuse = max(_e383, 0f);
        let _e385 = specFactor;
        specFactor = max(_e385, 0f);
    }
    let _e387 = specFactor;
    let _e391 = base;
    spec = ((vec4((pow(_e387, 10f) * 0.25f)) * _e391) * 0.8f);
    let _e394 = base;
    let _e395 = diffuse;
    let _e398 = spec;
    let _e400 = intens;
    out_color = (((_e394 * vec4(_e395)) + _e398) * vec4<f32>(_e400.x, _e400.y, _e400.z, 1f));
    let _e406 = base;
    let _e408 = lightColorRadius;
    let _e411 = spill;
    let _e413 = out_color;
    let _e415 = (_e413.xyz + ((_e406.xyz * _e408.xyz) * _e411));
    out_color[0u] = _e415.x;
    out_color[1u] = _e415.y;
    out_color[2u] = _e415.z;
    let _e424 = unnamed.eyePos[3u];
    if (_e424 > 0.5f) {
        let _e426 = dbgCascade;
        if (_e426 == 0i) {
            local_7 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e428 = dbgCascade;
            if (_e428 == 1i) {
                local_8 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e430 = dbgCascade;
                local_8 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e430 == 2i)));
            }
            let _e434 = local_8;
            local_7 = _e434;
        }
        let _e435 = local_7;
        tint = _e435;
        let _e436 = tint;
        let _e437 = out_color;
        let _e439 = (_e437.xyz * _e436);
        out_color[0u] = _e439.x;
        out_color[1u] = _e439.y;
        out_color[2u] = _e439.z;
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
