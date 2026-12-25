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

    let _e104 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e104 + 0.5f));
    let _e109 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e111 = fogType;
    let _e114 = fogType;
    return (((_e109 > 0.5f) && (_e111 >= 1i)) && (_e114 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e104 = wired_advanced_fog_enabled_u0028_();
    if !(_e104) {
        return 0f;
    }
    let _e107 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e107, 0.000001f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e112 + 0.5f));
    let _e115 = fogType_1;
    if (_e115 == 1i) {
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e119 <= 0f) {
            return 0f;
        }
        let _e121 = viewDepth;
        let _e124 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e121 / _e124), 0f, 1f);
    }
    let _e129 = unnamed.advancedFogColorDensity[3u];
    let _e131 = viewDepth;
    opticalDepth = (max(_e129, 0f) * _e131);
    let _e133 = fogType_1;
    if (_e133 == 2i) {
        let _e135 = opticalDepth;
        return clamp((1f - exp(-(_e135))), 0f, 1f);
    }
    let _e140 = opticalDepth;
    let _e141 = opticalDepth;
    return clamp((1f - exp(-((_e140 * _e141)))), 0f, 1f);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e104 = (*shell);
    filtered = (1f + ((_e104 - 1f) * 0.35f));
    let _e108 = (*opaque);
    let _e109 = filtered;
    let _e111 = (*opaque);
    let _e112 = filtered;
    return select(_e112, _e111, (_e108 < _e109));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_104_: bool;

    let _e107 = (*receiver);
    let _e108 = (*bias);
    z = (_e107 - _e108);
    let _e110 = (*modelDepth);
    let _e111 = z;
    let _e112 = (_e110 >= _e111);
    phi_104_ = _e112;
    if !(_e112) {
        let _e114 = (*worldDepth);
        let _e115 = (*modelDepth);
        let _e117 = (*worldDepth);
        let _e118 = z;
        phi_104_ = ((_e114 > _e115) && (_e117 < _e118));
    }
    let _e122 = phi_104_;
    if _e122 {
        return 1f;
    }
    let _e123 = (*receiver);
    let _e124 = (*modelDepth);
    gap = ((_e123 - _e124) * 8192f);
    let _e127 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e127)));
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

    let _e137 = (*receiver_1);
    let _e138 = (*bias_1);
    z_1 = (_e137 - _e138);
    let _e140 = (*d00_);
    let _e141 = (*d10_);
    let _e143 = (*d01_);
    let _e144 = (*d11_);
    let _e147 = z_1;
    if (min(min(_e140, _e141), min(_e143, _e144)) >= _e147) {
        return 1f;
    }
    let _e149 = (*worldDepth_1);
    param = _e149;
    let _e150 = (*d00_);
    param_1 = _e150;
    let _e151 = (*receiver_1);
    param_2 = _e151;
    let _e152 = (*bias_1);
    param_3 = _e152;
    let _e153 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e153;
    let _e154 = (*worldDepth_1);
    param_4 = _e154;
    let _e155 = (*d10_);
    param_5 = _e155;
    let _e156 = (*receiver_1);
    param_6 = _e156;
    let _e157 = (*bias_1);
    param_7 = _e157;
    let _e158 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e158;
    let _e159 = (*worldDepth_1);
    param_8 = _e159;
    let _e160 = (*d01_);
    param_9 = _e160;
    let _e161 = (*receiver_1);
    param_10 = _e161;
    let _e162 = (*bias_1);
    param_11 = _e162;
    let _e163 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c = _e163;
    let _e164 = (*worldDepth_1);
    param_12 = _e164;
    let _e165 = (*d11_);
    param_13 = _e165;
    let _e166 = (*receiver_1);
    param_14 = _e166;
    let _e167 = (*bias_1);
    param_15 = _e167;
    let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e168;
    let _e169 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e169);
    let _e171 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e171);
    let _e173 = a;
    let _e174 = b;
    let _e175 = a;
    let _e177 = (*x);
    row0_ = (_e173 + ((_e174 - _e175) * _e177));
    let _e180 = c;
    let _e181 = d;
    let _e182 = c;
    let _e184 = (*x);
    row1_ = (_e180 + ((_e181 - _e182) * _e184));
    let _e187 = row0_;
    let _e188 = row1_;
    let _e189 = row0_;
    let _e191 = (*y);
    mean = (_e187 + ((_e188 - _e189) * _e191));
    let _e194 = a;
    let _e195 = a;
    let _e197 = b;
    let _e198 = b;
    let _e200 = a;
    let _e201 = a;
    let _e204 = (*x);
    sq0_ = ((_e194 * _e195) + (((_e197 * _e198) - (_e200 * _e201)) * _e204));
    let _e207 = c;
    let _e208 = c;
    let _e210 = d;
    let _e211 = d;
    let _e213 = c;
    let _e214 = c;
    let _e217 = (*x);
    sq1_ = ((_e207 * _e208) + (((_e210 * _e211) - (_e213 * _e214)) * _e217));
    let _e220 = sq0_;
    let _e221 = sq1_;
    let _e222 = sq0_;
    let _e224 = (*y);
    let _e227 = mean;
    let _e228 = mean;
    variance = ((_e220 + ((_e221 - _e222) * _e224)) - (_e227 * _e228));
    let _e231 = mean;
    let _e232 = variance;
    return (_e231 - (1.75f * _e232));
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

    let _e115 = (*q);
    let _e121 = textureLoad(shadowMap, vec2<i32>(_e115.x, _e115.y), i32(_e115.z), 0i);
    let _e122 = (*q);
    let _e123 = (_e122 + vec3<i32>(1i, 0i, 0i));
    let _e129 = textureLoad(shadowMap, vec2<i32>(_e123.x, _e123.y), i32(_e123.z), 0i);
    let _e130 = (*q);
    let _e131 = (_e130 + vec3<i32>(0i, 1i, 0i));
    let _e137 = textureLoad(shadowMap, vec2<i32>(_e131.x, _e131.y), i32(_e131.z), 0i);
    let _e138 = (*q);
    let _e139 = (_e138 + vec3<i32>(1i, 1i, 0i));
    let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
    let _e146 = (*world);
    param_16 = _e146;
    param_17 = _e121.x;
    param_18 = _e129.x;
    param_19 = _e137.x;
    param_20 = _e145.x;
    let _e152 = (*f)[0u];
    param_21 = _e152;
    let _e154 = (*f)[1u];
    param_22 = _e154;
    let _e155 = (*z_2);
    param_23 = _e155;
    let _e156 = (*bias_2);
    param_24 = _e156;
    let _e157 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e157;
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
    var phi_377_: bool;
    var phi_384_: bool;

    (*outCascade) = 0i;
    c_1 = 0i;
    loop {
        let _e126 = c_1;
        if (_e126 < 3i) {
            let _e128 = c_1;
            let _e131 = unnamed.cascadeMVP[_e128];
            let _e132 = (*worldPos);
            p = (_e131 * vec4<f32>(_e132.x, _e132.y, _e132.z, 1f)).xyz;
            let _e140 = p[0u];
            let _e143 = p[1u];
            let _e146 = (max(abs(_e140), abs(_e143)) >= 0.99f);
            phi_377_ = _e146;
            if !(_e146) {
                let _e149 = p[2u];
                phi_377_ = (_e149 <= 0f);
            }
            let _e152 = phi_377_;
            phi_384_ = _e152;
            if !(_e152) {
                let _e155 = p[2u];
                phi_384_ = (_e155 >= 1f);
            }
            let _e158 = phi_384_;
            if _e158 {
                continue;
            }
            let _e159 = c_1;
            (*outCascade) = _e159;
            let _e160 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e160).y;
            let _e163 = p;
            let _e167 = edge;
            texel = ((_e163.xy + vec2(1f)) * (0.5f * f32(_e167)));
            let _e171 = texel;
            let _e172 = vec2<i32>(_e171);
            let _e173 = c_1;
            let _e176 = vec3<i32>(_e172.x, _e172.y, _e173);
            let _e182 = textureLoad(shadowMap, vec2<i32>(_e176.x, _e176.y), i32(_e176.z), 0i);
            world_1 = _e182.x;
            let _e184 = texel;
            let _e187 = vec2<i32>((_e184 - vec2(0.5f)));
            let _e188 = c_1;
            let _e192 = edge;
            q_1 = (vec3<i32>(_e187.x, _e187.y, _e188) + vec3<i32>(_e192, 0i, 0i));
            let _e195 = texel;
            f_1 = fract((_e195 - vec2(0.5f)));
            let _e199 = c_1;
            let _e200 = c_1;
            bias_3 = ((1.5f + (f32((_e199 * _e200)) * 2f)) / 8192f);
            let _e206 = q_1;
            param_25 = _e206;
            let _e207 = f_1;
            param_26 = _e207;
            let _e208 = world_1;
            param_27 = _e208;
            let _e210 = p[2u];
            param_28 = _e210;
            let _e211 = bias_3;
            param_29 = _e211;
            let _e212 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e212;
            let _e215 = unnamed.cascadeSplits[3u];
            if (_e215 <= 0f) {
                let _e217 = opaque_1;
                return _e217;
            }
            let _e218 = q_1;
            let _e219 = edge;
            param_30 = (_e218 + vec3<i32>(_e219, 0i, 0i));
            let _e222 = f_1;
            param_31 = _e222;
            let _e223 = world_1;
            param_32 = _e223;
            let _e225 = p[2u];
            param_33 = _e225;
            let _e226 = bias_3;
            param_34 = _e226;
            let _e227 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e227;
            let _e228 = opaque_1;
            param_35 = _e228;
            let _e229 = shell_1;
            param_36 = _e229;
            let _e230 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e230;
        } else {
            break;
        }
        continuing {
            let _e231 = c_1;
            c_1 = (_e231 + 1i);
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

    let _e124 = (*tag);
    bits = (u32(-(_e124)) - 1u);
    let _e128 = bits;
    inner = (f32((_e128 & 63u)) / 63f);
    let _e132 = bits;
    outer = (f32(((_e132 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e138 = bits;
    fill = (f32(((_e138 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e144 = bits;
    curve = ((_e144 >> bitcast<u32>(16u)) & 3u);
    let _e148 = bits;
    cookie = ((_e148 >> bitcast<u32>(18u)) & 3u);
    let _e152 = bits;
    bounce = (f32(((_e152 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e158 = (*toLight);
    let _e160 = (*axis);
    cosine = dot(-(_e158), _e160);
    let _e162 = outer;
    let _e163 = inner;
    let _e164 = cosine;
    cone = smoothstep(_e162, _e163, _e164);
    let _e166 = cookie;
    let _e168 = cone;
    if ((_e166 != 0u) && (_e168 > 0f)) {
        let _e172 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e172) < 0.99f)));
        let _e177 = up;
        let _e178 = (*axis);
        right = normalize(cross(_e177, _e178));
        let _e181 = (*toLight);
        let _e182 = right;
        let _e184 = (*toLight);
        let _e185 = (*axis);
        let _e186 = right;
        let _e190 = cosine;
        uv = (vec2<f32>(dot(_e181, _e182), dot(_e184, cross(_e185, _e186))) / vec2(max(_e190, 0.05f)));
        let _e194 = cookie;
        if (_e194 == 1u) {
            let _e197 = uv[0u];
            let _e200 = uv[1u];
            local = min(abs(_e197), abs(_e200));
        } else {
            let _e203 = cookie;
            if (_e203 == 2u) {
                let _e205 = uv;
                let _e206 = uv;
                local_1 = abs((dot(_e205, _e206) - 0.24f));
            } else {
                let _e211 = uv[0u];
                local_1 = abs((abs(_e211) - 0.32f));
            }
            let _e215 = local_1;
            local = _e215;
        }
        let _e216 = local;
        pattern = _e216;
        let _e217 = pattern;
        let _e221 = cone;
        cone = (_e221 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e217))));
    }
    let _e223 = (*distance2_);
    edge_1 = max((1f - _e223), 0f);
    let _e226 = curve;
    if (_e226 == 0u) {
        let _e228 = edge_1;
        local_2 = _e228;
    } else {
        let _e229 = curve;
        if (_e229 == 1u) {
            let _e231 = edge_1;
            let _e232 = edge_1;
            local_3 = (_e231 * _e232);
        } else {
            let _e234 = edge_1;
            let _e235 = edge_1;
            let _e237 = curve;
            let _e240 = (*distance2_);
            local_3 = ((_e234 * _e235) / (1f + (select(12f, 4f, (_e237 == 2u)) * _e240)));
        }
        let _e244 = local_3;
        local_2 = _e244;
    }
    let _e245 = local_2;
    radial = _e245;
    let _e246 = radial;
    let _e247 = fill;
    let _e248 = cone;
    let _e251 = bounce;
    let _e252 = edge_1;
    let _e254 = edge_1;
    return vec2<f32>((_e246 * mix(_e247, 1f, _e248)), ((_e251 * _e252) * _e254));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e113 = unnamed.packed_indices[0i][0u];
    let _e119 = unnamed.packed_indices[0i][0u];
    let _e124 = textureDimensions(wired_bindless_images[(_e113 & 4095u)], 0i);
    ts = vec2<i32>(_e124);
    let _e127 = (*tc)[0u];
    let _e129 = ts[0u];
    let _e132 = dpdx((_e127 * f32(_e129)));
    dx = max(abs(_e132), 0.001f);
    let _e136 = (*tc)[1u];
    let _e138 = ts[1u];
    let _e141 = dpdy((_e136 * f32(_e138)));
    dy = max(abs(_e141), 0.001f);
    let _e144 = dx;
    let _e145 = dy;
    dxy = max(_e144, _e145);
    let _e147 = dxy;
    scale = max((1f / _e147), 1f);
    let _e150 = (*threshold);
    let _e151 = (*alpha);
    let _e152 = (*threshold);
    let _e154 = scale;
    ac = (_e150 + ((_e151 - _e152) * _e154));
    let _e157 = ac;
    return _e157;
}

fn sRGBToLinear_u0028_vf3_u003b(c_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e105 = (*c_2);
    (*c_2) = max(_e105, vec3<f32>(0f, 0f, 0f));
    let _e107 = (*c_2);
    cutoff = (_e107 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e109 = (*c_2);
    lo = (_e109 / vec3(12.92f));
    let _e112 = (*c_2);
    hi = pow(((_e112 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e117 = hi;
    let _e118 = lo;
    let _e119 = cutoff;
    return mix(_e117, _e118, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e119));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_3: vec4<f32>;
    var param_37: vec3<f32>;

    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e116 = (*role);
    let _e118 = (*role);
    let _e123 = unnamed.packed_indices[(_e116 / 4u)][(_e118 % 4u)];
    let _e128 = (*uv_1);
    let _e129 = textureSample(wired_bindless_images[(_e113 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    c_3 = _e129;
    let _e130 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e130))) != 0i) {
        let _e135 = c_3;
        return _e135;
    }
    let _e136 = c_3;
    param_37 = _e136.xyz;
    let _e138 = sRGBToLinear_u0028_vf3_u003b((&param_37));
    c_3[0u] = _e138.x;
    c_3[1u] = _e138.y;
    c_3[2u] = _e138.z;
    let _e145 = c_3;
    return _e145;
}

fn main_1() {
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_38: u32;
    var param_39: vec2<f32>;
    var param_40: i32;
    var param_41: f32;
    var param_42: f32;
    var param_43: vec2<f32>;
    var param_44: f32;
    var param_45: f32;
    var param_46: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var scale_1: f32;
    var local_4: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_47: f32;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;
    var param_50: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_51: vec3<f32>;
    var param_52: f32;
    var param_53: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local_5: vec3<f32>;
    var local_6: vec3<f32>;

    let _e138 = frag_tex_coord_1;
    parallax_tc = _e138;
    let _e139 = N_1;
    Np = _e139;
    param_38 = 0u;
    let _e140 = parallax_tc;
    param_39 = _e140;
    param_40 = 0i;
    let _e141 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_38), (&param_39), (&param_40));
    base = _e141;
    if override_type_10_ {
        if override_type_10_1 {
            let _e143 = base[3u];
            base[3u] = select(0f, 1f, (_e143 > 0f));
        } else {
            if override_type_10_2 {
                let _e148 = base[3u];
                param_41 = alpha_test_value;
                param_42 = (1f - _e148);
                let _e150 = frag_tex_coord_1;
                param_43 = _e150;
                let _e151 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_41), (&param_42), (&param_43));
                base[3u] = _e151;
            } else {
                if override_type_10_3 {
                    param_44 = alpha_test_value;
                    let _e154 = base[3u];
                    param_45 = _e154;
                    let _e155 = frag_tex_coord_1;
                    param_46 = _e155;
                    let _e156 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_44), (&param_45), (&param_46));
                    base[3u] = _e156;
                }
            }
        }
    } else {
        if override_type_10_4 {
            let _e159 = base[3u];
            if (_e159 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_10_5 {
                let _e162 = base[3u];
                if (_e162 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_10_6 {
                    let _e165 = base[3u];
                    if (_e165 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e168 = unnamed.lightColor;
    lightColorRadius = _e168;
    let _e171 = unnamed.lightVector[3u];
    if (_e171 < 0f) {
        local_4 = 0f;
    } else {
        let _e173 = L_1;
        let _e177 = unnamed.lightVector;
        let _e182 = unnamed.lightVector[3u];
        local_4 = clamp((dot(-(_e173.xyz), _e177.xyz) * _e182), 0f, 1f);
    }
    let _e185 = local_4;
    scale_1 = _e185;
    let _e187 = unnamed.lightVector;
    let _e188 = scale_1;
    let _e190 = L_1;
    LL = ((_e187 * _e188) + _e190);
    let _e192 = LL;
    nL = normalize(_e192.xyz);
    let _e195 = V_1;
    nV = normalize(_e195.xyz);
    let _e198 = LL;
    let _e200 = LL;
    let _e204 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e198.xyz, _e200.xyz) * _e204));
    let _e207 = intensFactor;
    if (_e207 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e211 = unnamed.lightVector[3u];
    if (_e211 < 0f) {
        let _e213 = intensFactor;
        let _e217 = unnamed.lightVector[3u];
        param_47 = _e217;
        let _e219 = unnamed.lightVector;
        param_48 = _e219.xyz;
        let _e221 = nL;
        param_49 = _e221;
        param_50 = (1f - _e213);
        let _e222 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_47), (&param_48), (&param_49), (&param_50));
        weights = _e222;
        let _e224 = weights[0u];
        intensFactor = _e224;
        let _e226 = weights[1u];
        spill = _e226;
    }
    let _e227 = lightColorRadius;
    let _e229 = intensFactor;
    intens = (_e227.xyz * _e229);
    dbgCascade = 0i;
    let _e231 = shadowData_1;
    param_51 = _e231.xyz;
    let _e234 = shadowData_1[3u];
    param_52 = _e234;
    let _e235 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_51), (&param_52), (&param_53));
    let _e236 = param_53;
    dbgCascade = _e236;
    let _e237 = intens;
    intens = (_e237 * _e235);
    let _e239 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e239;
    let _e240 = fogAmount;
    let _e242 = base;
    let _e244 = (_e242.xyz * (1f - _e240));
    base[0u] = _e244.x;
    base[1u] = _e244.y;
    base[2u] = _e244.z;
    let _e251 = Np;
    let _e252 = nL;
    diffuse = dot(_e251, _e252);
    let _e254 = Np;
    let _e255 = nL;
    let _e256 = nV;
    specFactor = dot(_e254, normalize((_e255 + _e256)));
    if override_type_10_7 {
        let _e260 = diffuse;
        let _e261 = Np;
        let _e262 = nV;
        if ((_e260 * dot(_e261, _e262)) <= 0f) {
            discard;
        }
        let _e266 = diffuse;
        diffuse = abs(_e266);
        let _e268 = specFactor;
        specFactor = abs(_e268);
    } else {
        let _e270 = diffuse;
        diffuse = max(_e270, 0f);
        let _e272 = specFactor;
        specFactor = max(_e272, 0f);
    }
    let _e274 = specFactor;
    let _e278 = base;
    spec = ((vec4((pow(_e274, 10f) * 0.25f)) * _e278) * 0.8f);
    let _e281 = base;
    let _e282 = diffuse;
    let _e285 = spec;
    let _e287 = intens;
    out_color = (((_e281 * vec4(_e282)) + _e285) * vec4<f32>(_e287.x, _e287.y, _e287.z, 1f));
    let _e293 = base;
    let _e295 = lightColorRadius;
    let _e298 = spill;
    let _e300 = out_color;
    let _e302 = (_e300.xyz + ((_e293.xyz * _e295.xyz) * _e298));
    out_color[0u] = _e302.x;
    out_color[1u] = _e302.y;
    out_color[2u] = _e302.z;
    let _e311 = unnamed.eyePos[3u];
    if (_e311 > 0.5f) {
        let _e313 = dbgCascade;
        if (_e313 == 0i) {
            local_5 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e315 = dbgCascade;
            if (_e315 == 1i) {
                local_6 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e317 = dbgCascade;
                local_6 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e317 == 2i)));
            }
            let _e321 = local_6;
            local_5 = _e321;
        }
        let _e322 = local_5;
        tint = _e322;
        let _e323 = tint;
        let _e324 = out_color;
        let _e326 = (_e324.xyz * _e323);
        out_color[0u] = _e326.x;
        out_color[1u] = _e326.y;
        out_color[2u] = _e326.z;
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
