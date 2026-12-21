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
override override_type_8_: bool = (alpha_to_coverage != 0i);
@id(0) override alpha_test_func: i32 = 0i;
override override_type_8_1: bool = (alpha_test_func == 1i);
override override_type_8_2: bool = (alpha_test_func == 2i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_8_3: bool = (alpha_test_func == 3i);
override override_type_8_4: bool = (alpha_test_func == 1i);
override override_type_8_5: bool = (alpha_test_func == 2i);
override override_type_8_6: bool = (alpha_test_func == 3i);
@id(5) override abs_light: i32 = 0i;
override override_type_8_7: bool = (abs_light != 0i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(2) @binding(0)
var shadowMap: texture_2d_array<f32>;
@group(2) @binding(32)
var shadowMap_sampler: sampler;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> L_1: vec4<f32>;
var<private> V_1: vec4<f32>;
var<private> shadowData_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e101 + 0.5f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e108 = fogType;
    let _e111 = fogType;
    return (((_e106 > 0.5f) && (_e108 >= 1i)) && (_e111 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e101 = wired_advanced_fog_enabled_u0028_();
    if !(_e101) {
        return 0f;
    }
    let _e104 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e104, 0.000001f));
    let _e109 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e109 + 0.5f));
    let _e112 = fogType_1;
    if (_e112 == 1i) {
        let _e116 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e116 <= 0f) {
            return 0f;
        }
        let _e118 = viewDepth;
        let _e121 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e118 / _e121), 0f, 1f);
    }
    let _e126 = unnamed.advancedFogColorDensity[3u];
    let _e128 = viewDepth;
    opticalDepth = (max(_e126, 0f) * _e128);
    let _e130 = fogType_1;
    if (_e130 == 2i) {
        let _e132 = opticalDepth;
        return clamp((1f - exp(-(_e132))), 0f, 1f);
    }
    let _e137 = opticalDepth;
    let _e138 = opticalDepth;
    return clamp((1f - exp(-((_e137 * _e138)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_84_: bool;

    let _e105 = (*receiver);
    let _e106 = (*bias);
    z = (_e105 - _e106);
    let _e108 = (*worldDepth);
    let _e109 = z;
    world = select(1f, 0.88f, (_e108 < _e109));
    let _e112 = (*modelDepth);
    let _e113 = z;
    let _e114 = (_e112 >= _e113);
    phi_84_ = _e114;
    if !(_e114) {
        let _e116 = (*worldDepth);
        let _e117 = (*modelDepth);
        let _e119 = (*worldDepth);
        let _e120 = z;
        phi_84_ = ((_e116 > _e117) && (_e119 < _e120));
    }
    let _e124 = phi_84_;
    if _e124 {
        let _e125 = world;
        return _e125;
    }
    let _e126 = (*receiver);
    let _e127 = (*modelDepth);
    gap = ((_e126 - _e127) * 8192f);
    let _e130 = world;
    let _e131 = gap;
    return (_e130 * (0.48f + (0.52f * smoothstep(80f, 112f, _e131))));
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var world_1: f32;
    var model: f32;
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;
    var phi_161_: bool;
    var phi_168_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e110 = c;
        if (_e110 < 3i) {
            let _e112 = c;
            let _e115 = unnamed.cascadeMVP[_e112];
            let _e116 = (*worldPos);
            p = (_e115 * vec4<f32>(_e116.x, _e116.y, _e116.z, 1f)).xyz;
            let _e124 = p[0u];
            let _e127 = p[1u];
            let _e130 = (max(abs(_e124), abs(_e127)) >= 0.99f);
            phi_161_ = _e130;
            if !(_e130) {
                let _e133 = p[2u];
                phi_161_ = (_e133 <= 0f);
            }
            let _e136 = phi_161_;
            phi_168_ = _e136;
            if !(_e136) {
                let _e139 = p[2u];
                phi_168_ = (_e139 >= 1f);
            }
            let _e142 = phi_168_;
            if _e142 {
                continue;
            }
            let _e143 = c;
            (*outCascade) = _e143;
            let _e144 = p;
            let _e149 = vec2<i32>(((_e144.xy * 128f) + vec2(128f)));
            let _e150 = c;
            xy = vec3<i32>(_e149.x, _e149.y, _e150);
            let _e154 = xy;
            let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
            world_1 = _e160.x;
            let _e162 = xy;
            let _e163 = (_e162 + vec3<i32>(256i, 0i, 0i));
            let _e169 = textureLoad(shadowMap, vec2<i32>(_e163.x, _e163.y), i32(_e163.z), 0i);
            model = _e169.x;
            let _e171 = c;
            let _e172 = c;
            let _e178 = world_1;
            param = _e178;
            let _e179 = model;
            param_1 = _e179;
            let _e181 = p[2u];
            param_2 = _e181;
            param_3 = ((1.5f + (f32((_e171 * _e172)) * 2f)) / 8192f);
            let _e182 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e182;
        } else {
            break;
        }
        continuing {
            let _e183 = c;
            c = (_e183 + 1i);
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
    var edge: f32;
    var radial: f32;
    var local_2: f32;
    var local_3: f32;

    let _e121 = (*tag);
    bits = (u32(-(_e121)) - 1u);
    let _e125 = bits;
    inner = (f32((_e125 & 63u)) / 63f);
    let _e129 = bits;
    outer = (f32(((_e129 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e135 = bits;
    fill = (f32(((_e135 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e141 = bits;
    curve = ((_e141 >> bitcast<u32>(16u)) & 3u);
    let _e145 = bits;
    cookie = ((_e145 >> bitcast<u32>(18u)) & 3u);
    let _e149 = bits;
    bounce = (f32(((_e149 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e155 = (*toLight);
    let _e157 = (*axis);
    cosine = dot(-(_e155), _e157);
    let _e159 = outer;
    let _e160 = inner;
    let _e161 = cosine;
    cone = smoothstep(_e159, _e160, _e161);
    let _e163 = cookie;
    let _e165 = cone;
    if ((_e163 != 0u) && (_e165 > 0f)) {
        let _e169 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e169) < 0.99f)));
        let _e174 = up;
        let _e175 = (*axis);
        right = normalize(cross(_e174, _e175));
        let _e178 = (*toLight);
        let _e179 = right;
        let _e181 = (*toLight);
        let _e182 = (*axis);
        let _e183 = right;
        let _e187 = cosine;
        uv = (vec2<f32>(dot(_e178, _e179), dot(_e181, cross(_e182, _e183))) / vec2(max(_e187, 0.05f)));
        let _e191 = cookie;
        if (_e191 == 1u) {
            let _e194 = uv[0u];
            let _e197 = uv[1u];
            local = min(abs(_e194), abs(_e197));
        } else {
            let _e200 = cookie;
            if (_e200 == 2u) {
                let _e202 = uv;
                let _e203 = uv;
                local_1 = abs((dot(_e202, _e203) - 0.24f));
            } else {
                let _e208 = uv[0u];
                local_1 = abs((abs(_e208) - 0.32f));
            }
            let _e212 = local_1;
            local = _e212;
        }
        let _e213 = local;
        pattern = _e213;
        let _e214 = pattern;
        let _e218 = cone;
        cone = (_e218 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e214))));
    }
    let _e220 = (*distance2_);
    edge = max((1f - _e220), 0f);
    let _e223 = curve;
    if (_e223 == 0u) {
        let _e225 = edge;
        local_2 = _e225;
    } else {
        let _e226 = curve;
        if (_e226 == 1u) {
            let _e228 = edge;
            let _e229 = edge;
            local_3 = (_e228 * _e229);
        } else {
            let _e231 = edge;
            let _e232 = edge;
            let _e234 = curve;
            let _e237 = (*distance2_);
            local_3 = ((_e231 * _e232) / (1f + (select(12f, 4f, (_e234 == 2u)) * _e237)));
        }
        let _e241 = local_3;
        local_2 = _e241;
    }
    let _e242 = local_2;
    radial = _e242;
    let _e243 = radial;
    let _e244 = fill;
    let _e245 = cone;
    let _e248 = bounce;
    let _e249 = edge;
    let _e251 = edge;
    return vec2<f32>((_e243 * mix(_e244, 1f, _e245)), ((_e248 * _e249) * _e251));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e110 = unnamed.packed_indices[0i][0u];
    let _e116 = unnamed.packed_indices[0i][0u];
    let _e121 = textureDimensions(wired_bindless_images[(_e110 & 4095u)], 0i);
    ts = vec2<i32>(_e121);
    let _e124 = (*tc)[0u];
    let _e126 = ts[0u];
    let _e129 = dpdx((_e124 * f32(_e126)));
    dx = max(abs(_e129), 0.001f);
    let _e133 = (*tc)[1u];
    let _e135 = ts[1u];
    let _e138 = dpdy((_e133 * f32(_e135)));
    dy = max(abs(_e138), 0.001f);
    let _e141 = dx;
    let _e142 = dy;
    dxy = max(_e141, _e142);
    let _e144 = dxy;
    scale = max((1f / _e144), 1f);
    let _e147 = (*threshold);
    let _e148 = (*alpha);
    let _e149 = (*threshold);
    let _e151 = scale;
    ac = (_e147 + ((_e148 - _e149) * _e151));
    let _e154 = ac;
    return _e154;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e102 = (*c_1);
    (*c_1) = max(_e102, vec3<f32>(0f, 0f, 0f));
    let _e104 = (*c_1);
    cutoff = (_e104 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e106 = (*c_1);
    lo = (_e106 / vec3(12.92f));
    let _e109 = (*c_1);
    hi = pow(((_e109 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e114 = hi;
    let _e115 = lo;
    let _e116 = cutoff;
    return mix(_e114, _e115, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e116));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_4: vec3<f32>;

    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e125 = (*uv_1);
    let _e126 = textureSample(wired_bindless_images[(_e110 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    c_2 = _e126;
    let _e127 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e127))) != 0i) {
        let _e132 = c_2;
        return _e132;
    }
    let _e133 = c_2;
    param_4 = _e133.xyz;
    let _e135 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    c_2[0u] = _e135.x;
    c_2[1u] = _e135.y;
    c_2[2u] = _e135.z;
    let _e142 = c_2;
    return _e142;
}

fn main_1() {
    var fog: vec4<f32>;
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_5: u32;
    var param_6: vec2<f32>;
    var param_7: i32;
    var param_8: f32;
    var param_9: f32;
    var param_10: vec2<f32>;
    var param_11: f32;
    var param_12: f32;
    var param_13: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var scale_1: f32;
    var local_4: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_14: f32;
    var param_15: vec3<f32>;
    var param_16: vec3<f32>;
    var param_17: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_18: vec3<f32>;
    var param_19: f32;
    var param_20: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local_5: vec3<f32>;
    var local_6: vec3<f32>;

    let _e139 = unnamed.packed_indices[0i][1u];
    let _e145 = unnamed.packed_indices[0i][1u];
    let _e150 = fog_tex_coord_1;
    let _e151 = textureSample(wired_bindless_images[(_e139 & 4095u)], wired_bindless_samplers[((_e145 >> bitcast<u32>(12i)) & 255u)], _e150);
    fog = _e151;
    let _e152 = frag_tex_coord_1;
    parallax_tc = _e152;
    let _e153 = N_1;
    Np = _e153;
    param_5 = 0u;
    let _e154 = parallax_tc;
    param_6 = _e154;
    param_7 = 0i;
    let _e155 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    base = _e155;
    if override_type_8_ {
        if override_type_8_1 {
            let _e157 = base[3u];
            base[3u] = select(0f, 1f, (_e157 > 0f));
        } else {
            if override_type_8_2 {
                let _e162 = base[3u];
                param_8 = alpha_test_value;
                param_9 = (1f - _e162);
                let _e164 = frag_tex_coord_1;
                param_10 = _e164;
                let _e165 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_8), (&param_9), (&param_10));
                base[3u] = _e165;
            } else {
                if override_type_8_3 {
                    param_11 = alpha_test_value;
                    let _e168 = base[3u];
                    param_12 = _e168;
                    let _e169 = frag_tex_coord_1;
                    param_13 = _e169;
                    let _e170 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_11), (&param_12), (&param_13));
                    base[3u] = _e170;
                }
            }
        }
    } else {
        if override_type_8_4 {
            let _e173 = base[3u];
            if (_e173 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_5 {
                let _e176 = base[3u];
                if (_e176 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_6 {
                    let _e179 = base[3u];
                    if (_e179 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e182 = unnamed.lightColor;
    lightColorRadius = _e182;
    let _e185 = unnamed.lightVector[3u];
    if (_e185 < 0f) {
        local_4 = 0f;
    } else {
        let _e187 = L_1;
        let _e191 = unnamed.lightVector;
        let _e196 = unnamed.lightVector[3u];
        local_4 = clamp((dot(-(_e187.xyz), _e191.xyz) * _e196), 0f, 1f);
    }
    let _e199 = local_4;
    scale_1 = _e199;
    let _e201 = unnamed.lightVector;
    let _e202 = scale_1;
    let _e204 = L_1;
    LL = ((_e201 * _e202) + _e204);
    let _e206 = LL;
    nL = normalize(_e206.xyz);
    let _e209 = V_1;
    nV = normalize(_e209.xyz);
    let _e212 = LL;
    let _e214 = LL;
    let _e218 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e212.xyz, _e214.xyz) * _e218));
    let _e221 = intensFactor;
    if (_e221 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e225 = unnamed.lightVector[3u];
    if (_e225 < 0f) {
        let _e227 = intensFactor;
        let _e231 = unnamed.lightVector[3u];
        param_14 = _e231;
        let _e233 = unnamed.lightVector;
        param_15 = _e233.xyz;
        let _e235 = nL;
        param_16 = _e235;
        param_17 = (1f - _e227);
        let _e236 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_14), (&param_15), (&param_16), (&param_17));
        weights = _e236;
        let _e238 = weights[0u];
        intensFactor = _e238;
        let _e240 = weights[1u];
        spill = _e240;
    }
    let _e241 = lightColorRadius;
    let _e243 = intensFactor;
    intens = (_e241.xyz * _e243);
    dbgCascade = 0i;
    let _e245 = shadowData_1;
    param_18 = _e245.xyz;
    let _e248 = shadowData_1[3u];
    param_19 = _e248;
    let _e249 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    let _e250 = param_20;
    dbgCascade = _e250;
    let _e251 = intens;
    intens = (_e251 * _e249);
    let _e253 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e253;
    let _e254 = wired_advanced_fog_enabled_u0028_();
    if !(_e254) {
        let _e257 = fog[3u];
        fogAmount = _e257;
    }
    let _e258 = fogAmount;
    let _e260 = base;
    let _e262 = (_e260.xyz * (1f - _e258));
    base[0u] = _e262.x;
    base[1u] = _e262.y;
    base[2u] = _e262.z;
    let _e269 = Np;
    let _e270 = nL;
    diffuse = dot(_e269, _e270);
    let _e272 = Np;
    let _e273 = nL;
    let _e274 = nV;
    specFactor = dot(_e272, normalize((_e273 + _e274)));
    if override_type_8_7 {
        let _e278 = diffuse;
        let _e279 = Np;
        let _e280 = nV;
        if ((_e278 * dot(_e279, _e280)) <= 0f) {
            discard;
        }
        let _e284 = diffuse;
        diffuse = abs(_e284);
        let _e286 = specFactor;
        specFactor = abs(_e286);
    } else {
        let _e288 = diffuse;
        diffuse = max(_e288, 0f);
        let _e290 = specFactor;
        specFactor = max(_e290, 0f);
    }
    let _e292 = specFactor;
    let _e296 = base;
    spec = ((vec4((pow(_e292, 10f) * 0.25f)) * _e296) * 0.8f);
    let _e299 = base;
    let _e300 = diffuse;
    let _e303 = spec;
    let _e305 = intens;
    out_color = (((_e299 * vec4(_e300)) + _e303) * vec4<f32>(_e305.x, _e305.y, _e305.z, 1f));
    let _e311 = base;
    let _e313 = lightColorRadius;
    let _e316 = spill;
    let _e318 = out_color;
    let _e320 = (_e318.xyz + ((_e311.xyz * _e313.xyz) * _e316));
    out_color[0u] = _e320.x;
    out_color[1u] = _e320.y;
    out_color[2u] = _e320.z;
    let _e329 = unnamed.eyePos[3u];
    if (_e329 > 0.5f) {
        let _e331 = dbgCascade;
        if (_e331 == 0i) {
            local_5 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e333 = dbgCascade;
            if (_e333 == 1i) {
                local_6 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e335 = dbgCascade;
                local_6 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e335 == 2i)));
            }
            let _e339 = local_6;
            local_5 = _e339;
        }
        let _e340 = local_5;
        tint = _e340;
        let _e341 = tint;
        let _e342 = out_color;
        let _e344 = (_e342.xyz * _e341);
        out_color[0u] = _e344.x;
        out_color[1u] = _e344.y;
        out_color[2u] = _e344.z;
    }
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(2) L: vec4<f32>, @location(3) V: vec4<f32>, @location(6) shadowData: vec4<f32>) -> @location(0) vec4<f32> {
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
