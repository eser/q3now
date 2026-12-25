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

    let _e134 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e134 + 0.5f));
    let _e139 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e141 = fogType;
    let _e144 = fogType;
    return (((_e139 > 0.5f) && (_e141 >= 1i)) && (_e144 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e134 = wired_advanced_fog_enabled_u0028_();
    if !(_e134) {
        return 0f;
    }
    let _e137 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e137, 0.000001f));
    let _e142 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e142 + 0.5f));
    let _e145 = fogType_1;
    if (_e145 == 1i) {
        let _e149 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e149 <= 0f) {
            return 0f;
        }
        let _e151 = viewDepth;
        let _e154 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e151 / _e154), 0f, 1f);
    }
    let _e159 = unnamed.advancedFogColorDensity[3u];
    let _e161 = viewDepth;
    opticalDepth = (max(_e159, 0f) * _e161);
    let _e163 = fogType_1;
    if (_e163 == 2i) {
        let _e165 = opticalDepth;
        return clamp((1f - exp(-(_e165))), 0f, 1f);
    }
    let _e170 = opticalDepth;
    let _e171 = opticalDepth;
    return clamp((1f - exp(-((_e170 * _e171)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e134 = (*shell);
    filtered = (1f + ((_e134 - 1f) * 0.35f));
    let _e138 = (*opaque);
    let _e139 = filtered;
    let _e141 = (*opaque);
    let _e142 = filtered;
    return select(_e142, _e141, (_e138 < _e139));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_109_: bool;

    let _e137 = (*receiver);
    let _e138 = (*bias);
    z = (_e137 - _e138);
    let _e140 = (*modelDepth);
    let _e141 = z;
    let _e142 = (_e140 >= _e141);
    phi_109_ = _e142;
    if !(_e142) {
        let _e144 = (*worldDepth);
        let _e145 = (*modelDepth);
        let _e147 = (*worldDepth);
        let _e148 = z;
        phi_109_ = ((_e144 > _e145) && (_e147 < _e148));
    }
    let _e152 = phi_109_;
    if _e152 {
        return 1f;
    }
    let _e153 = (*receiver);
    let _e154 = (*modelDepth);
    gap = ((_e153 - _e154) * 8192f);
    let _e157 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e157)));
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

    let _e167 = (*receiver_1);
    let _e168 = (*bias_1);
    z_1 = (_e167 - _e168);
    let _e170 = (*d00_);
    let _e171 = (*d10_);
    let _e173 = (*d01_);
    let _e174 = (*d11_);
    let _e177 = z_1;
    if (min(min(_e170, _e171), min(_e173, _e174)) >= _e177) {
        return 1f;
    }
    let _e179 = (*worldDepth_1);
    param = _e179;
    let _e180 = (*d00_);
    param_1 = _e180;
    let _e181 = (*receiver_1);
    param_2 = _e181;
    let _e182 = (*bias_1);
    param_3 = _e182;
    let _e183 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e183;
    let _e184 = (*worldDepth_1);
    param_4 = _e184;
    let _e185 = (*d10_);
    param_5 = _e185;
    let _e186 = (*receiver_1);
    param_6 = _e186;
    let _e187 = (*bias_1);
    param_7 = _e187;
    let _e188 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e188;
    let _e189 = (*worldDepth_1);
    param_8 = _e189;
    let _e190 = (*d01_);
    param_9 = _e190;
    let _e191 = (*receiver_1);
    param_10 = _e191;
    let _e192 = (*bias_1);
    param_11 = _e192;
    let _e193 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e193;
    let _e194 = (*worldDepth_1);
    param_12 = _e194;
    let _e195 = (*d11_);
    param_13 = _e195;
    let _e196 = (*receiver_1);
    param_14 = _e196;
    let _e197 = (*bias_1);
    param_15 = _e197;
    let _e198 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e198;
    let _e199 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e199);
    let _e201 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e201);
    let _e203 = a;
    let _e204 = b;
    let _e205 = a;
    let _e207 = (*x);
    row0_ = (_e203 + ((_e204 - _e205) * _e207));
    let _e210 = c;
    let _e211 = d;
    let _e212 = c;
    let _e214 = (*x);
    row1_ = (_e210 + ((_e211 - _e212) * _e214));
    let _e217 = row0_;
    let _e218 = row1_;
    let _e219 = row0_;
    let _e221 = (*y);
    mean = (_e217 + ((_e218 - _e219) * _e221));
    let _e224 = a;
    let _e225 = a;
    let _e227 = b;
    let _e228 = b;
    let _e230 = a;
    let _e231 = a;
    let _e234 = (*x);
    sq0_ = ((_e224 * _e225) + (((_e227 * _e228) - (_e230 * _e231)) * _e234));
    let _e237 = c;
    let _e238 = c;
    let _e240 = d;
    let _e241 = d;
    let _e243 = c;
    let _e244 = c;
    let _e247 = (*x);
    sq1_ = ((_e237 * _e238) + (((_e240 * _e241) - (_e243 * _e244)) * _e247));
    let _e250 = sq0_;
    let _e251 = sq1_;
    let _e252 = sq0_;
    let _e254 = (*y);
    let _e257 = mean;
    let _e258 = mean;
    variance = ((_e250 + ((_e251 - _e252) * _e254)) - (_e257 * _e258));
    let _e261 = mean;
    let _e262 = variance;
    return (_e261 - (1.75f * _e262));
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

    let _e145 = (*q);
    let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
    let _e152 = (*q);
    let _e153 = (_e152 + vec3<i32>(1i, 0i, 0i));
    let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
    let _e160 = (*q);
    let _e161 = (_e160 + vec3<i32>(0i, 1i, 0i));
    let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
    let _e168 = (*q);
    let _e169 = (_e168 + vec3<i32>(1i, 1i, 0i));
    let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
    let _e176 = (*world);
    param_16 = _e176;
    param_17 = _e151.x;
    param_18 = _e159.x;
    param_19 = _e167.x;
    param_20 = _e175.x;
    let _e182 = (*f)[0u];
    param_21 = _e182;
    let _e184 = (*f)[1u];
    param_22 = _e184;
    let _e185 = (*z_2);
    param_23 = _e185;
    let _e186 = (*bias_2);
    param_24 = _e186;
    let _e187 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e187;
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
    var phi_381_: bool;
    var phi_388_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e156 = c_1;
        if (_e156 < 3i) {
            let _e158 = c_1;
            let _e161 = unnamed.cascadeMVP[_e158];
            let _e162 = (*worldPos);
            p = (_e161 * vec4<f32>(_e162.x, _e162.y, _e162.z, 1f)).xyz;
            let _e170 = p[0u];
            let _e173 = p[1u];
            let _e176 = (max(abs(_e170), abs(_e173)) >= 0.99f);
            phi_381_ = _e176;
            if !(_e176) {
                let _e179 = p[2u];
                phi_381_ = (_e179 <= 0f);
            }
            let _e182 = phi_381_;
            phi_388_ = _e182;
            if !(_e182) {
                let _e185 = p[2u];
                phi_388_ = (_e185 >= 1f);
            }
            let _e188 = phi_388_;
            if _e188 {
                continue;
            }
            let _e189 = c_1;
            (*outCascade) = _e189;
            let _e190 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e190).y;
            let _e193 = p;
            let _e197 = edge;
            texel = ((_e193.xy + vec2(1f)) * (0.5f * f32(_e197)));
            let _e201 = texel;
            let _e202 = vec2<i32>(_e201);
            let _e203 = c_1;
            let _e206 = vec3<i32>(_e202.x, _e202.y, _e203);
            let _e212 = textureLoad(shadowMap, vec2<i32>(_e206.x, _e206.y), i32(_e206.z), 0i);
            world_1 = _e212.x;
            let _e214 = texel;
            let _e217 = vec2<i32>((_e214 - vec2(0.5f)));
            let _e218 = c_1;
            let _e222 = edge;
            q_1 = (vec3<i32>(_e217.x, _e217.y, _e218) + vec3<i32>(_e222, 0i, 0i));
            let _e225 = texel;
            f_1 = fract((_e225 - vec2(0.5f)));
            let _e229 = c_1;
            let _e230 = c_1;
            bias_3 = ((1.5f + (f32((_e229 * _e230)) * 2f)) / 8192f);
            let _e236 = q_1;
            param_25 = _e236;
            let _e237 = f_1;
            param_26 = _e237;
            let _e238 = world_1;
            param_27 = _e238;
            let _e240 = p[2u];
            param_28 = _e240;
            let _e241 = bias_3;
            param_29 = _e241;
            let _e242 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e242;
            let _e245 = unnamed.cascadeSplits[3u];
            if (_e245 <= 0f) {
                let _e247 = opaque_1;
                return _e247;
            }
            let _e248 = q_1;
            let _e249 = edge;
            param_30 = (_e248 + vec3<i32>(_e249, 0i, 0i));
            let _e252 = f_1;
            param_31 = _e252;
            let _e253 = world_1;
            param_32 = _e253;
            let _e255 = p[2u];
            param_33 = _e255;
            let _e256 = bias_3;
            param_34 = _e256;
            let _e257 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e257;
            let _e258 = opaque_1;
            param_35 = _e258;
            let _e259 = shell_1;
            param_36 = _e259;
            let _e260 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e260;
        } else {
            break;
        }
        continuing {
            let _e261 = c_1;
            c_1 = (_e261 + 1i);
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

    let _e143 = unnamed.packed_indices[0i][0u];
    let _e149 = unnamed.packed_indices[0i][0u];
    let _e154 = textureDimensions(wired_bindless_images[(_e143 & 4095u)], 0i);
    ts = vec2<i32>(_e154);
    let _e157 = (*tc)[0u];
    let _e159 = ts[0u];
    let _e162 = dpdx((_e157 * f32(_e159)));
    dx = max(abs(_e162), 0.001f);
    let _e166 = (*tc)[1u];
    let _e168 = ts[1u];
    let _e171 = dpdy((_e166 * f32(_e168)));
    dy = max(abs(_e171), 0.001f);
    let _e174 = dx;
    let _e175 = dy;
    dxy = max(_e174, _e175);
    let _e177 = dxy;
    scale = max((1f / _e177), 1f);
    let _e180 = (*threshold);
    let _e181 = (*alpha);
    let _e182 = (*threshold);
    let _e184 = scale;
    ac = (_e180 + ((_e181 - _e182) * _e184));
    let _e187 = ac;
    return _e187;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e135 = (*c_2);
    (*c_2) = max(_e135, vec3<f32>(0f, 0f, 0f));
    let _e137 = (*c_2);
    cutoff = (_e137 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e139 = (*c_2);
    lo = (_e139 / vec3(12.92f));
    let _e142 = (*c_2);
    hi = pow(((_e142 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e147 = hi;
    let _e148 = lo;
    let _e149 = cutoff;
    return mix(_e147, _e148, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e149));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_37: vec3<f32>;

    let _e136 = (*role);
    let _e138 = (*role);
    let _e143 = unnamed.packed_indices[(_e136 / 4u)][(_e138 % 4u)];
    let _e146 = (*role);
    let _e148 = (*role);
    let _e153 = unnamed.packed_indices[(_e146 / 4u)][(_e148 % 4u)];
    let _e158 = (*uv);
    let _e159 = textureSample(wired_bindless_images[(_e143 & 4095u)], wired_bindless_samplers[((_e153 >> bitcast<u32>(12i)) & 255u)], _e158);
    c_3 = _e159;
    let _e160 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e160))) != 0i) {
        let _e165 = c_3;
        return _e165;
    }
    let _e166 = c_3;
    param_37 = _e166.xyz;
    let _e168 = sRGBToLinear_u0028_vf3_u003b((&param_37));
    c_3[0u] = _e168.x;
    c_3[1u] = _e168.y;
    c_3[2u] = _e168.z;
    let _e175 = c_3;
    return _e175;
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
    var phi_1089_: bool;

    let _e199 = (*lower);
    lo_1 = _e199.xyz;
    let _e201 = (*upper);
    hi_1 = _e201.xyz;
    let _e203 = (*ray);
    let _e206 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e203)) / max(abs(_e206), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e210 = lo_1;
    let _e211 = (*eye);
    let _e213 = inv;
    a_1 = ((_e210 - _e211) * _e213);
    let _e215 = hi_1;
    let _e216 = (*eye);
    let _e218 = inv;
    b_1 = ((_e215 - _e216) * _e218);
    let _e220 = a_1;
    let _e221 = b_1;
    nearT = min(_e220, _e221);
    let _e223 = a_1;
    let _e224 = b_1;
    farT = max(_e223, _e224);
    let _e227 = nearT[0u];
    let _e229 = nearT[1u];
    let _e231 = nearT[2u];
    enter = max(0f, max(_e227, max(_e229, _e231)));
    let _e236 = farT[0u];
    let _e238 = farT[1u];
    let _e240 = farT[2u];
    leave = min(1f, min(_e236, min(_e238, _e240)));
    let _e244 = leave;
    let _e245 = enter;
    if (_e244 <= _e245) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e248 = (*lower)[3u];
    let _e250 = scale_1;
    p_1 = floor((vec4(_e248) / _e250));
    let _e254 = (*upper)[3u];
    let _e256 = scale_1;
    q_2 = floor((vec4(_e254) / _e256));
    let _e259 = p_1;
    let _e260 = p_1;
    p_1 = ((_e259 - (floor((_e260 / vec4(64f))) * 64f)) / vec4(63f));
    let _e268 = q_2;
    let _e269 = q_2;
    q_2 = ((_e268 - (floor((_e269 / vec4(64f))) * 64f)) / vec4(63f));
    let _e277 = hi_1;
    let _e278 = lo_1;
    extent = ((_e277 - _e278) + vec3<f32>(0f, 0f, 128f));
    let _e281 = lo_1;
    let _e282 = p_1;
    let _e284 = extent;
    lightA = (_e281 + (_e282.xyz * _e284));
    let _e287 = lo_1;
    let _e288 = q_2;
    let _e290 = extent;
    lightB = (_e287 + (_e288.xyz * _e290));
    let _e294 = hi_1[2u];
    let _e296 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e294 - _e296) * 0.4f)));
    let _e301 = (*ray);
    distanceToSurface = max(length(_e301), 0.0001f);
    let _e304 = (*ray);
    let _e305 = distanceToSurface;
    direction = (_e304 / vec3(_e305));
    let _e308 = leave;
    let _e309 = enter;
    strideT = ((_e308 - _e309) * 0.25f);
    let _e312 = distanceToSurface;
    let _e313 = strideT;
    let _e315 = (*extinction);
    stepStops = ((_e312 * _e313) * _e315);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e317 = lo_1;
    let _e318 = (*lamp);
    let _e321 = (*lamp)[3u];
    gridLo = max(_e317, (_e318.xyz - vec3(_e321)));
    let _e325 = hi_1;
    let _e326 = (*lamp);
    let _e329 = (*lamp)[3u];
    gridHi = min(_e325, (_e326.xyz + vec3(_e329)));
    let _e333 = gridHi;
    let _e334 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e333 - _e334), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e338 = i;
        if (_e338 < 4i) {
            let _e340 = (*eye);
            let _e341 = (*ray);
            let _e342 = enter;
            let _e343 = i;
            let _e346 = strideT;
            pos = (_e340 + (_e341 * (_e342 + ((f32(_e343) + 0.5f) * _e346))));
            let _e352 = hi_1[2u];
            let _e354 = pos[2u];
            height = max((_e352 - _e354), 0f);
            let _e357 = pos;
            fold = sin(dot(_e357, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e360 = fold;
            let _e361 = pos;
            let _e363 = fold;
            strata = (_e360 * sin((dot(_e361, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e363)));
            let _e367 = height;
            let _e368 = strata;
            layer = max(0f, (_e367 * (1f + (0.32f * _e368))));
            let _e373 = edge_1;
            let _e374 = layer;
            let _e376 = height;
            let _e382 = strata;
            density = ((smoothstep(0f, _e373, _e374) * (0.78f + (0.42f * min((_e376 / 64f), 1f)))) * (1f + (0.22f * _e382)));
            let _e386 = transmission;
            let _e387 = stepStops;
            let _e389 = density;
            nextT = (_e386 * exp2((-(_e387) * _e389)));
            let _e393 = lightA;
            let _e394 = pos;
            da = (_e393 - _e394);
            let _e396 = lightB;
            let _e397 = pos;
            db = (_e396 - _e397);
            let _e399 = da;
            let _e400 = da;
            fallA = (16384f / (16384f + dot(_e399, _e400)));
            let _e404 = db;
            let _e405 = db;
            fallB = (16384f / (16384f + dot(_e404, _e405)));
            let _e410 = p_1[3u];
            let _e411 = fallA;
            let _e413 = direction;
            let _e414 = da;
            let _e417 = fallA;
            let _e424 = q_2[3u];
            let _e425 = fallB;
            let _e427 = direction;
            let _e428 = db;
            let _e431 = fallB;
            direct = (((_e410 * _e411) * (1f + (((0.65f * dot(_e413, _e414)) * sqrt(_e417)) / 128f))) + ((_e424 * _e425) * (1f + (((0.65f * dot(_e427, _e428)) * sqrt(_e431)) / 128f))));
            let _e439 = p_1[3u];
            let _e441 = q_2[3u];
            let _e445 = direct;
            source = ((1f - (0.12f * max(_e439, _e441))) + (1.1f * _e445));
            let _e448 = transmission;
            let _e449 = nextT;
            let _e451 = source;
            let _e453 = scatter;
            scatter = (_e453 + ((_e448 - _e449) * _e451));
            let _e455 = (*lamp);
            let _e457 = pos;
            toLamp = (_e455.xyz - _e457);
            let _e459 = toLamp;
            let _e460 = toLamp;
            d2_ = dot(_e459, _e460);
            let _e463 = (*lamp)[3u];
            let _e464 = (_e463 > 0f);
            phi_1089_ = _e464;
            if _e464 {
                let _e465 = d2_;
                let _e467 = (*lamp)[3u];
                let _e469 = (*lamp)[3u];
                phi_1089_ = (_e465 < (_e467 * _e469));
            }
            let _e473 = phi_1089_;
            if _e473 {
                let _e474 = pos;
                let _e475 = gridLo;
                let _e477 = gridScale;
                uv_1 = clamp((((_e474 - _e475) * _e477) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e481 = uv_1;
                cell = min(floor(_e481), vec3<f32>(6f, 6f, 1f));
                let _e484 = uv_1;
                let _e485 = cell;
                w = (_e484 - _e485);
                let _e488 = cell[0u];
                x_1 = i32(_e488);
                let _e490 = x_1;
                if (_e490 < 4i) {
                    let _e492 = x_1;
                    let _e495 = (*maskA)[(_e492 & 3i)];
                    local = _e495;
                } else {
                    let _e496 = x_1;
                    let _e499 = (*maskB)[(_e496 & 3i)];
                    local = _e499;
                }
                let _e500 = local;
                a0_ = _e500;
                let _e501 = x_1;
                if (_e501 < 3i) {
                    let _e503 = x_1;
                    let _e507 = (*maskA)[((_e503 + 1i) & 3i)];
                    local_1 = _e507;
                } else {
                    let _e508 = x_1;
                    let _e512 = (*maskB)[((_e508 + 1i) & 3i)];
                    local_1 = _e512;
                }
                let _e513 = local_1;
                a1_ = _e513;
                let _e514 = a0_;
                let _e515 = a1_;
                let _e516 = a0_;
                let _e517 = a1_;
                let _e520 = cell[1u];
                let _e523 = cell[2u];
                packedBits = ((vec4<f32>(_e514, _e515, _e516, _e517) * exp2((-(_e520) - (8f * _e523)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e529 = packedBits;
                bits = floor(_e529);
                let _e531 = bits;
                shifted = floor((_e531 * 0.5f));
                let _e534 = bits;
                let _e535 = shifted;
                let _e538 = shifted;
                let _e539 = shifted;
                let _e545 = w[1u];
                vis = mix((_e534 - (_e535 * 2f)), (_e538 - (floor((_e539 * 0.5f)) * 2f)), vec4(_e545));
                let _e548 = vis;
                let _e550 = vis;
                let _e553 = w[0u];
                slices = mix(_e548.xz, _e550.yw, vec2(_e553));
                let _e557 = slices[0u];
                let _e559 = slices[1u];
                let _e561 = w[2u];
                visibility = mix(_e557, _e559, _e561);
                let _e563 = d2_;
                let _e565 = (*lamp)[3u];
                let _e567 = (*lamp)[3u];
                radial = (1f - (_e563 / (_e565 * _e567)));
                let _e571 = direction;
                let _e572 = toLamp;
                let _e574 = d2_;
                mu = (dot(_e571, _e572) / sqrt((_e574 + 64f)));
                let _e578 = mu;
                denom = (1.2025f - (0.9f * _e578));
                let _e581 = denom;
                let _e582 = denom;
                phase = (0.7975f / (_e581 * sqrt(_e582)));
                let _e586 = transmission;
                let _e587 = nextT;
                let _e589 = visibility;
                let _e591 = radial;
                let _e593 = radial;
                let _e595 = phase;
                let _e597 = shaft;
                shaft = (_e597 + (((((_e586 - _e587) * _e589) * _e591) * _e593) * _e595));
            }
            let _e599 = nextT;
            transmission = _e599;
            continue;
        } else {
            break;
        }
        continuing {
            let _e600 = i;
            i = (_e600 + 1i);
        }
    }
    let _e602 = transmission;
    let _e603 = scatter;
    let _e604 = shaft;
    return vec3<f32>(_e602, _e603, _e604);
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
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_55: vec3<f32>;
    var param_56: f32;
    var param_57: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local_2: vec3<f32>;
    var local_3: vec3<f32>;

    let _e172 = unnamed.fogEyeT[3u];
    if (_e172 > 0f) {
        let _e174 = fog_tex_coord_1;
        let _e176 = unnamed.fogEyeT;
        let _e180 = unnamed.fogEyeT;
        param_38 = _e180.xyz;
        param_39 = (_e174 - _e176.xyz);
        let _e183 = unnamed.fogDistanceVector;
        param_40 = _e183;
        let _e185 = unnamed.fogDepthVector;
        param_41 = _e185;
        let _e188 = unnamed.fogEyeT[3u];
        param_42 = _e188;
        param_43 = vec4<f32>(0f, 0f, 0f, 0f);
        param_44 = vec4<f32>(0f, 0f, 0f, 0f);
        param_45 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e189 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_38), (&param_39), (&param_40), (&param_41), (&param_42), (&param_43), (&param_44), (&param_45));
        transfer = _e189;
        let _e191 = transfer[0u];
        opacity = (1f - _e191);
        let _e194 = transfer[1u];
        let _e195 = opacity;
        let _e198 = vec3((_e194 / max(_e195, 0.000001f)));
        let _e199 = opacity;
        fog = vec4<f32>(_e198.x, _e198.y, _e198.z, _e199);
    } else {
        let _e207 = unnamed.packed_indices[0i][1u];
        let _e213 = unnamed.packed_indices[0i][1u];
        let _e218 = fog_tex_coord_1;
        let _e220 = textureSample(wired_bindless_images[(_e207 & 4095u)], wired_bindless_samplers[((_e213 >> bitcast<u32>(12i)) & 255u)], _e218.xy);
        fog = _e220;
    }
    let _e221 = frag_tex_coord_1;
    parallax_tc = _e221;
    let _e222 = N_1;
    Np = _e222;
    param_46 = 0u;
    let _e223 = parallax_tc;
    param_47 = _e223;
    param_48 = 0i;
    let _e224 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_46), (&param_47), (&param_48));
    base = _e224;
    if override_type_10_ {
        if override_type_10_1 {
            let _e226 = base[3u];
            base[3u] = select(0f, 1f, (_e226 > 0f));
        } else {
            if override_type_10_2 {
                let _e231 = base[3u];
                param_49 = alpha_test_value;
                param_50 = (1f - _e231);
                let _e233 = frag_tex_coord_1;
                param_51 = _e233;
                let _e234 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_49), (&param_50), (&param_51));
                base[3u] = _e234;
            } else {
                if override_type_10_3 {
                    param_52 = alpha_test_value;
                    let _e237 = base[3u];
                    param_53 = _e237;
                    let _e238 = frag_tex_coord_1;
                    param_54 = _e238;
                    let _e239 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_52), (&param_53), (&param_54));
                    base[3u] = _e239;
                }
            }
        }
    } else {
        if override_type_10_4 {
            let _e242 = base[3u];
            if (_e242 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_10_5 {
                let _e245 = base[3u];
                if (_e245 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_10_6 {
                    let _e248 = base[3u];
                    if (_e248 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e251 = unnamed.lightColor;
    lightColorRadius = _e251;
    let _e252 = L_1;
    nL = normalize(_e252.xyz);
    let _e255 = V_1;
    nV = normalize(_e255.xyz);
    let _e258 = L_1;
    let _e260 = L_1;
    let _e264 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e258.xyz, _e260.xyz) * _e264));
    let _e267 = intensFactor;
    if (_e267 <= 0f) {
        discard;
    }
    let _e269 = lightColorRadius;
    let _e271 = intensFactor;
    intens = (_e269.xyz * _e271);
    dbgCascade = 0i;
    let _e273 = shadowData_1;
    param_55 = _e273.xyz;
    let _e276 = shadowData_1[3u];
    param_56 = _e276;
    let _e277 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    let _e278 = param_57;
    dbgCascade = _e278;
    let _e279 = intens;
    intens = (_e279 * _e277);
    let _e281 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e281;
    let _e282 = wired_advanced_fog_enabled_u0028_();
    if !(_e282) {
        let _e285 = fog[3u];
        fogAmount = _e285;
    }
    let _e286 = fogAmount;
    let _e288 = base;
    let _e290 = (_e288.xyz * (1f - _e286));
    base[0u] = _e290.x;
    base[1u] = _e290.y;
    base[2u] = _e290.z;
    let _e297 = Np;
    let _e298 = nL;
    diffuse = dot(_e297, _e298);
    let _e300 = Np;
    let _e301 = nL;
    let _e302 = nV;
    specFactor = dot(_e300, normalize((_e301 + _e302)));
    if override_type_10_7 {
        let _e306 = diffuse;
        let _e307 = Np;
        let _e308 = nV;
        if ((_e306 * dot(_e307, _e308)) <= 0f) {
            discard;
        }
        let _e312 = diffuse;
        diffuse = abs(_e312);
        let _e314 = specFactor;
        specFactor = abs(_e314);
    } else {
        let _e316 = diffuse;
        diffuse = max(_e316, 0f);
        let _e318 = specFactor;
        specFactor = max(_e318, 0f);
    }
    let _e320 = specFactor;
    let _e324 = base;
    spec = ((vec4((pow(_e320, 10f) * 0.25f)) * _e324) * 0.8f);
    let _e327 = base;
    let _e328 = diffuse;
    let _e331 = spec;
    let _e333 = intens;
    out_color = (((_e327 * vec4(_e328)) + _e331) * vec4<f32>(_e333.x, _e333.y, _e333.z, 1f));
    let _e341 = unnamed.eyePos[3u];
    if (_e341 > 0.5f) {
        let _e343 = dbgCascade;
        if (_e343 == 0i) {
            local_2 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e345 = dbgCascade;
            if (_e345 == 1i) {
                local_3 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e347 = dbgCascade;
                local_3 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e347 == 2i)));
            }
            let _e351 = local_3;
            local_2 = _e351;
        }
        let _e352 = local_2;
        tint = _e352;
        let _e353 = tint;
        let _e354 = out_color;
        let _e356 = (_e354.xyz * _e353);
        out_color[0u] = _e356.x;
        out_color[1u] = _e356.y;
        out_color[2u] = _e356.z;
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
