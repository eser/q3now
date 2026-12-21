enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    lightPos: vec4<f32>,
    lightColor: vec4<f32>,
    lightVector: vec4<f32>,
    _pad_to_cascadeMVP: array<vec4<f32>, 5>,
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
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> L_1: vec4<f32>;
var<private> V_1: vec4<f32>;
var<private> shadowData_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e105 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e105 + 0.5f));
    let _e110 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e112 = fogType;
    let _e115 = fogType;
    return (((_e110 > 0.5f) && (_e112 >= 1i)) && (_e115 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e105 = wired_advanced_fog_enabled_u0028_();
    if !(_e105) {
        return 0f;
    }
    let _e108 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e108, 0.000001f));
    let _e113 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e113 + 0.5f));
    let _e116 = fogType_1;
    if (_e116 == 1i) {
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e120 <= 0f) {
            return 0f;
        }
        let _e122 = viewDepth;
        let _e125 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e122 / _e125), 0f, 1f);
    }
    let _e130 = unnamed.advancedFogColorDensity[3u];
    let _e132 = viewDepth;
    opticalDepth = (max(_e130, 0f) * _e132);
    let _e134 = fogType_1;
    if (_e134 == 2i) {
        let _e136 = opticalDepth;
        return clamp((1f - exp(-(_e136))), 0f, 1f);
    }
    let _e141 = opticalDepth;
    let _e142 = opticalDepth;
    return clamp((1f - exp(-((_e141 * _e142)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>, worldDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var world: f32;
    var filtered: f32;

    let _e109 = (*worldDepth);
    let _e110 = (*receiver);
    let _e111 = (*bias);
    world = select(1f, 0.88f, (_e109 < (_e110 - _e111)));
    let _e115 = world;
    let _e116 = (*shell);
    let _e117 = world;
    filtered = (_e115 + ((_e116 - _e117) * 0.35f));
    let _e121 = (*opaque);
    let _e122 = filtered;
    let _e124 = (*opaque);
    let _e125 = filtered;
    return select(_e125, _e124, (_e121 < _e122));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z: f32;
    var world_1: f32;
    var gap: f32;
    var phi_114_: bool;

    let _e109 = (*receiver_1);
    let _e110 = (*bias_1);
    z = (_e109 - _e110);
    let _e112 = (*worldDepth_1);
    let _e113 = z;
    world_1 = select(1f, 0.88f, (_e112 < _e113));
    let _e116 = (*modelDepth);
    let _e117 = z;
    let _e118 = (_e116 >= _e117);
    phi_114_ = _e118;
    if !(_e118) {
        let _e120 = (*worldDepth_1);
        let _e121 = (*modelDepth);
        let _e123 = (*worldDepth_1);
        let _e124 = z;
        phi_114_ = ((_e120 > _e121) && (_e123 < _e124));
    }
    let _e128 = phi_114_;
    if _e128 {
        let _e129 = world_1;
        return _e129;
    }
    let _e130 = (*receiver_1);
    let _e131 = (*modelDepth);
    gap = ((_e130 - _e131) * 8192f);
    let _e134 = world_1;
    let _e135 = gap;
    return (_e134 * (0.48f + (0.52f * smoothstep(80f, 112f, _e135))));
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

    let _e138 = (*receiver_2);
    let _e139 = (*bias_2);
    z_1 = (_e138 - _e139);
    let _e141 = (*d00_);
    let _e142 = z_1;
    let _e144 = (*d10_);
    let _e145 = z_1;
    let _e148 = (*d01_);
    let _e149 = z_1;
    let _e152 = (*d11_);
    let _e153 = z_1;
    if ((((_e141 >= _e142) && (_e144 >= _e145)) && (_e148 >= _e149)) && (_e152 >= _e153)) {
        let _e156 = (*worldDepth_2);
        let _e157 = z_1;
        return select(1f, 0.88f, (_e156 < _e157));
    }
    let _e160 = (*worldDepth_2);
    param = _e160;
    let _e161 = (*d00_);
    param_1 = _e161;
    let _e162 = (*receiver_2);
    param_2 = _e162;
    let _e163 = (*bias_2);
    param_3 = _e163;
    let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e164;
    let _e165 = (*worldDepth_2);
    param_4 = _e165;
    let _e166 = (*d10_);
    param_5 = _e166;
    let _e167 = (*receiver_2);
    param_6 = _e167;
    let _e168 = (*bias_2);
    param_7 = _e168;
    let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e169;
    let _e170 = (*worldDepth_2);
    param_8 = _e170;
    let _e171 = (*d01_);
    param_9 = _e171;
    let _e172 = (*receiver_2);
    param_10 = _e172;
    let _e173 = (*bias_2);
    param_11 = _e173;
    let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e174;
    let _e175 = (*worldDepth_2);
    param_12 = _e175;
    let _e176 = (*d11_);
    param_13 = _e176;
    let _e177 = (*receiver_2);
    param_14 = _e177;
    let _e178 = (*bias_2);
    param_15 = _e178;
    let _e179 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e179;
    let _e180 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e180);
    let _e182 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e182);
    let _e184 = a;
    let _e185 = b;
    let _e186 = a;
    let _e188 = (*x);
    row0_ = (_e184 + ((_e185 - _e186) * _e188));
    let _e191 = c;
    let _e192 = d;
    let _e193 = c;
    let _e195 = (*x);
    row1_ = (_e191 + ((_e192 - _e193) * _e195));
    let _e198 = row0_;
    let _e199 = row1_;
    let _e200 = row0_;
    let _e202 = (*y);
    mean = (_e198 + ((_e199 - _e200) * _e202));
    let _e205 = a;
    let _e206 = a;
    let _e208 = b;
    let _e209 = b;
    let _e211 = a;
    let _e212 = a;
    let _e215 = (*x);
    sq0_ = ((_e205 * _e206) + (((_e208 * _e209) - (_e211 * _e212)) * _e215));
    let _e218 = c;
    let _e219 = c;
    let _e221 = d;
    let _e222 = d;
    let _e224 = c;
    let _e225 = c;
    let _e228 = (*x);
    sq1_ = ((_e218 * _e219) + (((_e221 * _e222) - (_e224 * _e225)) * _e228));
    let _e231 = sq0_;
    let _e232 = sq1_;
    let _e233 = sq0_;
    let _e235 = (*y);
    let _e238 = mean;
    let _e239 = mean;
    variance = ((_e231 + ((_e232 - _e233) * _e235)) - (_e238 * _e239));
    let _e242 = mean;
    let _e243 = variance;
    return (_e242 - (1.75f * _e243));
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

    let _e116 = (*q);
    let _e122 = textureLoad(shadowMap, vec2<i32>(_e116.x, _e116.y), i32(_e116.z), 0i);
    let _e123 = (*q);
    let _e124 = (_e123 + vec3<i32>(1i, 0i, 0i));
    let _e130 = textureLoad(shadowMap, vec2<i32>(_e124.x, _e124.y), i32(_e124.z), 0i);
    let _e131 = (*q);
    let _e132 = (_e131 + vec3<i32>(0i, 1i, 0i));
    let _e138 = textureLoad(shadowMap, vec2<i32>(_e132.x, _e132.y), i32(_e132.z), 0i);
    let _e139 = (*q);
    let _e140 = (_e139 + vec3<i32>(1i, 1i, 0i));
    let _e146 = textureLoad(shadowMap, vec2<i32>(_e140.x, _e140.y), i32(_e140.z), 0i);
    let _e147 = (*world_2);
    param_16 = _e147;
    param_17 = _e122.x;
    param_18 = _e130.x;
    param_19 = _e138.x;
    param_20 = _e146.x;
    let _e153 = (*f)[0u];
    param_21 = _e153;
    let _e155 = (*f)[1u];
    param_22 = _e155;
    let _e156 = (*z_2);
    param_23 = _e156;
    let _e157 = (*bias_3);
    param_24 = _e157;
    let _e158 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e158;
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
    var phi_408_: bool;
    var phi_415_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e130 = c_1;
        if (_e130 < 3i) {
            let _e132 = c_1;
            let _e135 = unnamed.cascadeMVP[_e132];
            let _e136 = (*worldPos);
            p = (_e135 * vec4<f32>(_e136.x, _e136.y, _e136.z, 1f)).xyz;
            let _e144 = p[0u];
            let _e147 = p[1u];
            let _e150 = (max(abs(_e144), abs(_e147)) >= 0.99f);
            phi_408_ = _e150;
            if !(_e150) {
                let _e153 = p[2u];
                phi_408_ = (_e153 <= 0f);
            }
            let _e156 = phi_408_;
            phi_415_ = _e156;
            if !(_e156) {
                let _e159 = p[2u];
                phi_415_ = (_e159 >= 1f);
            }
            let _e162 = phi_415_;
            if _e162 {
                continue;
            }
            let _e163 = c_1;
            (*outCascade) = _e163;
            let _e164 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e164).y;
            let _e167 = p;
            let _e171 = edge;
            texel = ((_e167.xy + vec2(1f)) * (0.5f * f32(_e171)));
            let _e175 = texel;
            let _e176 = vec2<i32>(_e175);
            let _e177 = c_1;
            let _e180 = vec3<i32>(_e176.x, _e176.y, _e177);
            let _e186 = textureLoad(shadowMap, vec2<i32>(_e180.x, _e180.y), i32(_e180.z), 0i);
            world_3 = _e186.x;
            let _e188 = texel;
            let _e191 = vec2<i32>((_e188 - vec2(0.5f)));
            let _e192 = c_1;
            let _e196 = edge;
            q_1 = (vec3<i32>(_e191.x, _e191.y, _e192) + vec3<i32>(_e196, 0i, 0i));
            let _e199 = texel;
            f_1 = fract((_e199 - vec2(0.5f)));
            let _e203 = c_1;
            let _e204 = c_1;
            bias_4 = ((1.5f + (f32((_e203 * _e204)) * 2f)) / 8192f);
            let _e210 = q_1;
            param_25 = _e210;
            let _e211 = f_1;
            param_26 = _e211;
            let _e212 = world_3;
            param_27 = _e212;
            let _e214 = p[2u];
            param_28 = _e214;
            let _e215 = bias_4;
            param_29 = _e215;
            let _e216 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e216;
            let _e219 = unnamed.cascadeSplits[3u];
            if (_e219 <= 0f) {
                let _e221 = opaque_1;
                return _e221;
            }
            let _e222 = q_1;
            let _e223 = edge;
            param_30 = (_e222 + vec3<i32>(_e223, 0i, 0i));
            let _e226 = f_1;
            param_31 = _e226;
            let _e227 = world_3;
            param_32 = _e227;
            let _e229 = p[2u];
            param_33 = _e229;
            let _e230 = bias_4;
            param_34 = _e230;
            let _e231 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e231;
            let _e232 = opaque_1;
            param_35 = _e232;
            let _e233 = shell_1;
            param_36 = _e233;
            let _e234 = world_3;
            param_37 = _e234;
            let _e236 = p[2u];
            param_38 = _e236;
            let _e237 = bias_4;
            param_39 = _e237;
            let _e238 = wired_csm_shell_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            return _e238;
        } else {
            break;
        }
        continuing {
            let _e239 = c_1;
            c_1 = (_e239 + 1i);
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

    let _e125 = (*tag);
    bits = (u32(-(_e125)) - 1u);
    let _e129 = bits;
    inner = (f32((_e129 & 63u)) / 63f);
    let _e133 = bits;
    outer = (f32(((_e133 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e139 = bits;
    fill = (f32(((_e139 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e145 = bits;
    curve = ((_e145 >> bitcast<u32>(16u)) & 3u);
    let _e149 = bits;
    cookie = ((_e149 >> bitcast<u32>(18u)) & 3u);
    let _e153 = bits;
    bounce = (f32(((_e153 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e159 = (*toLight);
    let _e161 = (*axis);
    cosine = dot(-(_e159), _e161);
    let _e163 = outer;
    let _e164 = inner;
    let _e165 = cosine;
    cone = smoothstep(_e163, _e164, _e165);
    let _e167 = cookie;
    let _e169 = cone;
    if ((_e167 != 0u) && (_e169 > 0f)) {
        let _e173 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e173) < 0.99f)));
        let _e178 = up;
        let _e179 = (*axis);
        right = normalize(cross(_e178, _e179));
        let _e182 = (*toLight);
        let _e183 = right;
        let _e185 = (*toLight);
        let _e186 = (*axis);
        let _e187 = right;
        let _e191 = cosine;
        uv = (vec2<f32>(dot(_e182, _e183), dot(_e185, cross(_e186, _e187))) / vec2(max(_e191, 0.05f)));
        let _e195 = cookie;
        if (_e195 == 1u) {
            let _e198 = uv[0u];
            let _e201 = uv[1u];
            local = min(abs(_e198), abs(_e201));
        } else {
            let _e204 = cookie;
            if (_e204 == 2u) {
                let _e206 = uv;
                let _e207 = uv;
                local_1 = abs((dot(_e206, _e207) - 0.24f));
            } else {
                let _e212 = uv[0u];
                local_1 = abs((abs(_e212) - 0.32f));
            }
            let _e216 = local_1;
            local = _e216;
        }
        let _e217 = local;
        pattern = _e217;
        let _e218 = pattern;
        let _e222 = cone;
        cone = (_e222 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e218))));
    }
    let _e224 = (*distance2_);
    edge_1 = max((1f - _e224), 0f);
    let _e227 = curve;
    if (_e227 == 0u) {
        let _e229 = edge_1;
        local_2 = _e229;
    } else {
        let _e230 = curve;
        if (_e230 == 1u) {
            let _e232 = edge_1;
            let _e233 = edge_1;
            local_3 = (_e232 * _e233);
        } else {
            let _e235 = edge_1;
            let _e236 = edge_1;
            let _e238 = curve;
            let _e241 = (*distance2_);
            local_3 = ((_e235 * _e236) / (1f + (select(12f, 4f, (_e238 == 2u)) * _e241)));
        }
        let _e245 = local_3;
        local_2 = _e245;
    }
    let _e246 = local_2;
    radial = _e246;
    let _e247 = radial;
    let _e248 = fill;
    let _e249 = cone;
    let _e252 = bounce;
    let _e253 = edge_1;
    let _e255 = edge_1;
    return vec2<f32>((_e247 * mix(_e248, 1f, _e249)), ((_e252 * _e253) * _e255));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e114 = unnamed.packed_indices[0i][0u];
    let _e120 = unnamed.packed_indices[0i][0u];
    let _e125 = textureDimensions(wired_bindless_images[(_e114 & 4095u)], 0i);
    ts = vec2<i32>(_e125);
    let _e128 = (*tc)[0u];
    let _e130 = ts[0u];
    let _e133 = dpdx((_e128 * f32(_e130)));
    dx = max(abs(_e133), 0.001f);
    let _e137 = (*tc)[1u];
    let _e139 = ts[1u];
    let _e142 = dpdy((_e137 * f32(_e139)));
    dy = max(abs(_e142), 0.001f);
    let _e145 = dx;
    let _e146 = dy;
    dxy = max(_e145, _e146);
    let _e148 = dxy;
    scale = max((1f / _e148), 1f);
    let _e151 = (*threshold);
    let _e152 = (*alpha);
    let _e153 = (*threshold);
    let _e155 = scale;
    ac = (_e151 + ((_e152 - _e153) * _e155));
    let _e158 = ac;
    return _e158;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e106 = (*c_2);
    (*c_2) = max(_e106, vec3<f32>(0f, 0f, 0f));
    let _e108 = (*c_2);
    cutoff = (_e108 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e110 = (*c_2);
    lo = (_e110 / vec3(12.92f));
    let _e113 = (*c_2);
    hi = pow(((_e113 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e118 = hi;
    let _e119 = lo;
    let _e120 = cutoff;
    return mix(_e118, _e119, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e120));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_40: vec3<f32>;

    let _e107 = (*role);
    let _e109 = (*role);
    let _e114 = unnamed.packed_indices[(_e107 / 4u)][(_e109 % 4u)];
    let _e117 = (*role);
    let _e119 = (*role);
    let _e124 = unnamed.packed_indices[(_e117 / 4u)][(_e119 % 4u)];
    let _e129 = (*uv_1);
    let _e130 = textureSample(wired_bindless_images[(_e114 & 4095u)], wired_bindless_samplers[((_e124 >> bitcast<u32>(12i)) & 255u)], _e129);
    c_3 = _e130;
    let _e131 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e131))) != 0i) {
        let _e136 = c_3;
        return _e136;
    }
    let _e137 = c_3;
    param_40 = _e137.xyz;
    let _e139 = sRGBToLinear_u0028_vf3_u003b((&param_40));
    c_3[0u] = _e139.x;
    c_3[1u] = _e139.y;
    c_3[2u] = _e139.z;
    let _e146 = c_3;
    return _e146;
}

fn main_1() {
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_41: u32;
    var param_42: vec2<f32>;
    var param_43: i32;
    var param_44: f32;
    var param_45: f32;
    var param_46: vec2<f32>;
    var param_47: f32;
    var param_48: f32;
    var param_49: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var scale_1: f32;
    var local_4: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_50: f32;
    var param_51: vec3<f32>;
    var param_52: vec3<f32>;
    var param_53: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_54: vec3<f32>;
    var param_55: f32;
    var param_56: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local_5: vec3<f32>;
    var local_6: vec3<f32>;

    let _e139 = frag_tex_coord_1;
    parallax_tc = _e139;
    let _e140 = N_1;
    Np = _e140;
    param_41 = 0u;
    let _e141 = parallax_tc;
    param_42 = _e141;
    param_43 = 0i;
    let _e142 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_41), (&param_42), (&param_43));
    base = _e142;
    if override_type_10_ {
        if override_type_10_1 {
            let _e144 = base[3u];
            base[3u] = select(0f, 1f, (_e144 > 0f));
        } else {
            if override_type_10_2 {
                let _e149 = base[3u];
                param_44 = alpha_test_value;
                param_45 = (1f - _e149);
                let _e151 = frag_tex_coord_1;
                param_46 = _e151;
                let _e152 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_44), (&param_45), (&param_46));
                base[3u] = _e152;
            } else {
                if override_type_10_3 {
                    param_47 = alpha_test_value;
                    let _e155 = base[3u];
                    param_48 = _e155;
                    let _e156 = frag_tex_coord_1;
                    param_49 = _e156;
                    let _e157 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_47), (&param_48), (&param_49));
                    base[3u] = _e157;
                }
            }
        }
    } else {
        if override_type_10_4 {
            let _e160 = base[3u];
            if (_e160 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_10_5 {
                let _e163 = base[3u];
                if (_e163 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_10_6 {
                    let _e166 = base[3u];
                    if (_e166 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e169 = unnamed.lightColor;
    lightColorRadius = _e169;
    let _e172 = unnamed.lightVector[3u];
    if (_e172 < 0f) {
        local_4 = 0f;
    } else {
        let _e174 = L_1;
        let _e178 = unnamed.lightVector;
        let _e183 = unnamed.lightVector[3u];
        local_4 = clamp((dot(-(_e174.xyz), _e178.xyz) * _e183), 0f, 1f);
    }
    let _e186 = local_4;
    scale_1 = _e186;
    let _e188 = unnamed.lightVector;
    let _e189 = scale_1;
    let _e191 = L_1;
    LL = ((_e188 * _e189) + _e191);
    let _e193 = LL;
    nL = normalize(_e193.xyz);
    let _e196 = V_1;
    nV = normalize(_e196.xyz);
    let _e199 = LL;
    let _e201 = LL;
    let _e205 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e199.xyz, _e201.xyz) * _e205));
    let _e208 = intensFactor;
    if (_e208 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e212 = unnamed.lightVector[3u];
    if (_e212 < 0f) {
        let _e214 = intensFactor;
        let _e218 = unnamed.lightVector[3u];
        param_50 = _e218;
        let _e220 = unnamed.lightVector;
        param_51 = _e220.xyz;
        let _e222 = nL;
        param_52 = _e222;
        param_53 = (1f - _e214);
        let _e223 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_50), (&param_51), (&param_52), (&param_53));
        weights = _e223;
        let _e225 = weights[0u];
        intensFactor = _e225;
        let _e227 = weights[1u];
        spill = _e227;
    }
    let _e228 = lightColorRadius;
    let _e230 = intensFactor;
    intens = (_e228.xyz * _e230);
    dbgCascade = 0i;
    let _e232 = shadowData_1;
    param_54 = _e232.xyz;
    let _e235 = shadowData_1[3u];
    param_55 = _e235;
    let _e236 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    let _e237 = param_56;
    dbgCascade = _e237;
    let _e238 = intens;
    intens = (_e238 * _e236);
    let _e240 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e240;
    let _e241 = fogAmount;
    let _e243 = base;
    let _e245 = (_e243.xyz * (1f - _e241));
    base[0u] = _e245.x;
    base[1u] = _e245.y;
    base[2u] = _e245.z;
    let _e252 = Np;
    let _e253 = nL;
    diffuse = dot(_e252, _e253);
    let _e255 = Np;
    let _e256 = nL;
    let _e257 = nV;
    specFactor = dot(_e255, normalize((_e256 + _e257)));
    if override_type_10_7 {
        let _e261 = diffuse;
        let _e262 = Np;
        let _e263 = nV;
        if ((_e261 * dot(_e262, _e263)) <= 0f) {
            discard;
        }
        let _e267 = diffuse;
        diffuse = abs(_e267);
        let _e269 = specFactor;
        specFactor = abs(_e269);
    } else {
        let _e271 = diffuse;
        diffuse = max(_e271, 0f);
        let _e273 = specFactor;
        specFactor = max(_e273, 0f);
    }
    let _e275 = specFactor;
    let _e279 = base;
    spec = ((vec4((pow(_e275, 10f) * 0.25f)) * _e279) * 0.8f);
    let _e282 = base;
    let _e283 = diffuse;
    let _e286 = spec;
    let _e288 = intens;
    out_color = (((_e282 * vec4(_e283)) + _e286) * vec4<f32>(_e288.x, _e288.y, _e288.z, 1f));
    let _e294 = base;
    let _e296 = lightColorRadius;
    let _e299 = spill;
    let _e301 = out_color;
    let _e303 = (_e301.xyz + ((_e294.xyz * _e296.xyz) * _e299));
    out_color[0u] = _e303.x;
    out_color[1u] = _e303.y;
    out_color[2u] = _e303.z;
    let _e312 = unnamed.eyePos[3u];
    if (_e312 > 0.5f) {
        let _e314 = dbgCascade;
        if (_e314 == 0i) {
            local_5 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e316 = dbgCascade;
            if (_e316 == 1i) {
                local_6 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e318 = dbgCascade;
                local_6 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e318 == 2i)));
            }
            let _e322 = local_6;
            local_5 = _e322;
        }
        let _e323 = local_5;
        tint = _e323;
        let _e324 = tint;
        let _e325 = out_color;
        let _e327 = (_e325.xyz * _e324);
        out_color[0u] = _e327.x;
        out_color[1u] = _e327.y;
        out_color[2u] = _e327.z;
    }
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(2) L: vec4<f32>, @location(3) V: vec4<f32>, @location(6) shadowData: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    L_1 = L;
    V_1 = V;
    shadowData_1 = shadowData;
    main_1();
    let _e13 = out_color;
    return _e13;
}
