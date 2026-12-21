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
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> L_1: vec4<f32>;
var<private> V_1: vec4<f32>;
var<private> shadowData_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e102 + 0.5f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e109 = fogType;
    let _e112 = fogType;
    return (((_e107 > 0.5f) && (_e109 >= 1i)) && (_e112 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e102 = wired_advanced_fog_enabled_u0028_();
    if !(_e102) {
        return 0f;
    }
    let _e105 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e105, 0.000001f));
    let _e110 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e110 + 0.5f));
    let _e113 = fogType_1;
    if (_e113 == 1i) {
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e117 <= 0f) {
            return 0f;
        }
        let _e119 = viewDepth;
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e119 / _e122), 0f, 1f);
    }
    let _e127 = unnamed.advancedFogColorDensity[3u];
    let _e129 = viewDepth;
    opticalDepth = (max(_e127, 0f) * _e129);
    let _e131 = fogType_1;
    if (_e131 == 2i) {
        let _e133 = opticalDepth;
        return clamp((1f - exp(-(_e133))), 0f, 1f);
    }
    let _e138 = opticalDepth;
    let _e139 = opticalDepth;
    return clamp((1f - exp(-((_e138 * _e139)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_84_: bool;

    let _e106 = (*receiver);
    let _e107 = (*bias);
    z = (_e106 - _e107);
    let _e109 = (*worldDepth);
    let _e110 = z;
    world = select(1f, 0.88f, (_e109 < _e110));
    let _e113 = (*modelDepth);
    let _e114 = z;
    let _e115 = (_e113 >= _e114);
    phi_84_ = _e115;
    if !(_e115) {
        let _e117 = (*worldDepth);
        let _e118 = (*modelDepth);
        let _e120 = (*worldDepth);
        let _e121 = z;
        phi_84_ = ((_e117 > _e118) && (_e120 < _e121));
    }
    let _e125 = phi_84_;
    if _e125 {
        let _e126 = world;
        return _e126;
    }
    let _e127 = (*receiver);
    let _e128 = (*modelDepth);
    gap = ((_e127 - _e128) * 8192f);
    let _e131 = world;
    let _e132 = gap;
    return (_e131 * (0.48f + (0.52f * smoothstep(80f, 112f, _e132))));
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
    var phi_162_: bool;
    var phi_169_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e111 = c;
        if (_e111 < 3i) {
            let _e113 = c;
            let _e116 = unnamed.cascadeMVP[_e113];
            let _e117 = (*worldPos);
            p = (_e116 * vec4<f32>(_e117.x, _e117.y, _e117.z, 1f)).xyz;
            let _e125 = p[0u];
            let _e128 = p[1u];
            let _e131 = (max(abs(_e125), abs(_e128)) >= 0.99f);
            phi_162_ = _e131;
            if !(_e131) {
                let _e134 = p[2u];
                phi_162_ = (_e134 <= 0f);
            }
            let _e137 = phi_162_;
            phi_169_ = _e137;
            if !(_e137) {
                let _e140 = p[2u];
                phi_169_ = (_e140 >= 1f);
            }
            let _e143 = phi_169_;
            if _e143 {
                continue;
            }
            let _e144 = c;
            (*outCascade) = _e144;
            let _e145 = p;
            let _e150 = vec2<i32>(((_e145.xy * 128f) + vec2(128f)));
            let _e151 = c;
            xy = vec3<i32>(_e150.x, _e150.y, _e151);
            let _e155 = xy;
            let _e161 = textureLoad(shadowMap, vec2<i32>(_e155.x, _e155.y), i32(_e155.z), 0i);
            world_1 = _e161.x;
            let _e163 = xy;
            let _e164 = (_e163 + vec3<i32>(256i, 0i, 0i));
            let _e170 = textureLoad(shadowMap, vec2<i32>(_e164.x, _e164.y), i32(_e164.z), 0i);
            model = _e170.x;
            let _e172 = c;
            let _e173 = c;
            let _e179 = world_1;
            param = _e179;
            let _e180 = model;
            param_1 = _e180;
            let _e182 = p[2u];
            param_2 = _e182;
            param_3 = ((1.5f + (f32((_e172 * _e173)) * 2f)) / 8192f);
            let _e183 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e183;
        } else {
            break;
        }
        continuing {
            let _e184 = c;
            c = (_e184 + 1i);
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

    let _e122 = (*tag);
    bits = (u32(-(_e122)) - 1u);
    let _e126 = bits;
    inner = (f32((_e126 & 63u)) / 63f);
    let _e130 = bits;
    outer = (f32(((_e130 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e136 = bits;
    fill = (f32(((_e136 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e142 = bits;
    curve = ((_e142 >> bitcast<u32>(16u)) & 3u);
    let _e146 = bits;
    cookie = ((_e146 >> bitcast<u32>(18u)) & 3u);
    let _e150 = bits;
    bounce = (f32(((_e150 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e156 = (*toLight);
    let _e158 = (*axis);
    cosine = dot(-(_e156), _e158);
    let _e160 = outer;
    let _e161 = inner;
    let _e162 = cosine;
    cone = smoothstep(_e160, _e161, _e162);
    let _e164 = cookie;
    let _e166 = cone;
    if ((_e164 != 0u) && (_e166 > 0f)) {
        let _e170 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e170) < 0.99f)));
        let _e175 = up;
        let _e176 = (*axis);
        right = normalize(cross(_e175, _e176));
        let _e179 = (*toLight);
        let _e180 = right;
        let _e182 = (*toLight);
        let _e183 = (*axis);
        let _e184 = right;
        let _e188 = cosine;
        uv = (vec2<f32>(dot(_e179, _e180), dot(_e182, cross(_e183, _e184))) / vec2(max(_e188, 0.05f)));
        let _e192 = cookie;
        if (_e192 == 1u) {
            let _e195 = uv[0u];
            let _e198 = uv[1u];
            local = min(abs(_e195), abs(_e198));
        } else {
            let _e201 = cookie;
            if (_e201 == 2u) {
                let _e203 = uv;
                let _e204 = uv;
                local_1 = abs((dot(_e203, _e204) - 0.24f));
            } else {
                let _e209 = uv[0u];
                local_1 = abs((abs(_e209) - 0.32f));
            }
            let _e213 = local_1;
            local = _e213;
        }
        let _e214 = local;
        pattern = _e214;
        let _e215 = pattern;
        let _e219 = cone;
        cone = (_e219 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e215))));
    }
    let _e221 = (*distance2_);
    edge = max((1f - _e221), 0f);
    let _e224 = curve;
    if (_e224 == 0u) {
        let _e226 = edge;
        local_2 = _e226;
    } else {
        let _e227 = curve;
        if (_e227 == 1u) {
            let _e229 = edge;
            let _e230 = edge;
            local_3 = (_e229 * _e230);
        } else {
            let _e232 = edge;
            let _e233 = edge;
            let _e235 = curve;
            let _e238 = (*distance2_);
            local_3 = ((_e232 * _e233) / (1f + (select(12f, 4f, (_e235 == 2u)) * _e238)));
        }
        let _e242 = local_3;
        local_2 = _e242;
    }
    let _e243 = local_2;
    radial = _e243;
    let _e244 = radial;
    let _e245 = fill;
    let _e246 = cone;
    let _e249 = bounce;
    let _e250 = edge;
    let _e252 = edge;
    return vec2<f32>((_e244 * mix(_e245, 1f, _e246)), ((_e249 * _e250) * _e252));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e111 = unnamed.packed_indices[0i][0u];
    let _e117 = unnamed.packed_indices[0i][0u];
    let _e122 = textureDimensions(wired_bindless_images[(_e111 & 4095u)], 0i);
    ts = vec2<i32>(_e122);
    let _e125 = (*tc)[0u];
    let _e127 = ts[0u];
    let _e130 = dpdx((_e125 * f32(_e127)));
    dx = max(abs(_e130), 0.001f);
    let _e134 = (*tc)[1u];
    let _e136 = ts[1u];
    let _e139 = dpdy((_e134 * f32(_e136)));
    dy = max(abs(_e139), 0.001f);
    let _e142 = dx;
    let _e143 = dy;
    dxy = max(_e142, _e143);
    let _e145 = dxy;
    scale = max((1f / _e145), 1f);
    let _e148 = (*threshold);
    let _e149 = (*alpha);
    let _e150 = (*threshold);
    let _e152 = scale;
    ac = (_e148 + ((_e149 - _e150) * _e152));
    let _e155 = ac;
    return _e155;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e103 = (*c_1);
    (*c_1) = max(_e103, vec3<f32>(0f, 0f, 0f));
    let _e105 = (*c_1);
    cutoff = (_e105 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e107 = (*c_1);
    lo = (_e107 / vec3(12.92f));
    let _e110 = (*c_1);
    hi = pow(((_e110 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e115 = hi;
    let _e116 = lo;
    let _e117 = cutoff;
    return mix(_e115, _e116, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e117));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_4: vec3<f32>;

    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e114 = (*role);
    let _e116 = (*role);
    let _e121 = unnamed.packed_indices[(_e114 / 4u)][(_e116 % 4u)];
    let _e126 = (*uv_1);
    let _e127 = textureSample(wired_bindless_images[(_e111 & 4095u)], wired_bindless_samplers[((_e121 >> bitcast<u32>(12i)) & 255u)], _e126);
    c_2 = _e127;
    let _e128 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e128))) != 0i) {
        let _e133 = c_2;
        return _e133;
    }
    let _e134 = c_2;
    param_4 = _e134.xyz;
    let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    c_2[0u] = _e136.x;
    c_2[1u] = _e136.y;
    c_2[2u] = _e136.z;
    let _e143 = c_2;
    return _e143;
}

fn main_1() {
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

    let _e136 = frag_tex_coord_1;
    parallax_tc = _e136;
    let _e137 = N_1;
    Np = _e137;
    param_5 = 0u;
    let _e138 = parallax_tc;
    param_6 = _e138;
    param_7 = 0i;
    let _e139 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    base = _e139;
    if override_type_8_ {
        if override_type_8_1 {
            let _e141 = base[3u];
            base[3u] = select(0f, 1f, (_e141 > 0f));
        } else {
            if override_type_8_2 {
                let _e146 = base[3u];
                param_8 = alpha_test_value;
                param_9 = (1f - _e146);
                let _e148 = frag_tex_coord_1;
                param_10 = _e148;
                let _e149 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_8), (&param_9), (&param_10));
                base[3u] = _e149;
            } else {
                if override_type_8_3 {
                    param_11 = alpha_test_value;
                    let _e152 = base[3u];
                    param_12 = _e152;
                    let _e153 = frag_tex_coord_1;
                    param_13 = _e153;
                    let _e154 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_11), (&param_12), (&param_13));
                    base[3u] = _e154;
                }
            }
        }
    } else {
        if override_type_8_4 {
            let _e157 = base[3u];
            if (_e157 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_5 {
                let _e160 = base[3u];
                if (_e160 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_6 {
                    let _e163 = base[3u];
                    if (_e163 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e166 = unnamed.lightColor;
    lightColorRadius = _e166;
    let _e169 = unnamed.lightVector[3u];
    if (_e169 < 0f) {
        local_4 = 0f;
    } else {
        let _e171 = L_1;
        let _e175 = unnamed.lightVector;
        let _e180 = unnamed.lightVector[3u];
        local_4 = clamp((dot(-(_e171.xyz), _e175.xyz) * _e180), 0f, 1f);
    }
    let _e183 = local_4;
    scale_1 = _e183;
    let _e185 = unnamed.lightVector;
    let _e186 = scale_1;
    let _e188 = L_1;
    LL = ((_e185 * _e186) + _e188);
    let _e190 = LL;
    nL = normalize(_e190.xyz);
    let _e193 = V_1;
    nV = normalize(_e193.xyz);
    let _e196 = LL;
    let _e198 = LL;
    let _e202 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e196.xyz, _e198.xyz) * _e202));
    let _e205 = intensFactor;
    if (_e205 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e209 = unnamed.lightVector[3u];
    if (_e209 < 0f) {
        let _e211 = intensFactor;
        let _e215 = unnamed.lightVector[3u];
        param_14 = _e215;
        let _e217 = unnamed.lightVector;
        param_15 = _e217.xyz;
        let _e219 = nL;
        param_16 = _e219;
        param_17 = (1f - _e211);
        let _e220 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_14), (&param_15), (&param_16), (&param_17));
        weights = _e220;
        let _e222 = weights[0u];
        intensFactor = _e222;
        let _e224 = weights[1u];
        spill = _e224;
    }
    let _e225 = lightColorRadius;
    let _e227 = intensFactor;
    intens = (_e225.xyz * _e227);
    dbgCascade = 0i;
    let _e229 = shadowData_1;
    param_18 = _e229.xyz;
    let _e232 = shadowData_1[3u];
    param_19 = _e232;
    let _e233 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    let _e234 = param_20;
    dbgCascade = _e234;
    let _e235 = intens;
    intens = (_e235 * _e233);
    let _e237 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e237;
    let _e238 = fogAmount;
    let _e240 = base;
    let _e242 = (_e240.xyz * (1f - _e238));
    base[0u] = _e242.x;
    base[1u] = _e242.y;
    base[2u] = _e242.z;
    let _e249 = Np;
    let _e250 = nL;
    diffuse = dot(_e249, _e250);
    let _e252 = Np;
    let _e253 = nL;
    let _e254 = nV;
    specFactor = dot(_e252, normalize((_e253 + _e254)));
    if override_type_8_7 {
        let _e258 = diffuse;
        let _e259 = Np;
        let _e260 = nV;
        if ((_e258 * dot(_e259, _e260)) <= 0f) {
            discard;
        }
        let _e264 = diffuse;
        diffuse = abs(_e264);
        let _e266 = specFactor;
        specFactor = abs(_e266);
    } else {
        let _e268 = diffuse;
        diffuse = max(_e268, 0f);
        let _e270 = specFactor;
        specFactor = max(_e270, 0f);
    }
    let _e272 = specFactor;
    let _e276 = base;
    spec = ((vec4((pow(_e272, 10f) * 0.25f)) * _e276) * 0.8f);
    let _e279 = base;
    let _e280 = diffuse;
    let _e283 = spec;
    let _e285 = intens;
    out_color = (((_e279 * vec4(_e280)) + _e283) * vec4<f32>(_e285.x, _e285.y, _e285.z, 1f));
    let _e291 = base;
    let _e293 = lightColorRadius;
    let _e296 = spill;
    let _e298 = out_color;
    let _e300 = (_e298.xyz + ((_e291.xyz * _e293.xyz) * _e296));
    out_color[0u] = _e300.x;
    out_color[1u] = _e300.y;
    out_color[2u] = _e300.z;
    let _e309 = unnamed.eyePos[3u];
    if (_e309 > 0.5f) {
        let _e311 = dbgCascade;
        if (_e311 == 0i) {
            local_5 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e313 = dbgCascade;
            if (_e313 == 1i) {
                local_6 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e315 = dbgCascade;
                local_6 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e315 == 2i)));
            }
            let _e319 = local_6;
            local_5 = _e319;
        }
        let _e320 = local_5;
        tint = _e320;
        let _e321 = tint;
        let _e322 = out_color;
        let _e324 = (_e322.xyz * _e321);
        out_color[0u] = _e324.x;
        out_color[1u] = _e324.y;
        out_color[2u] = _e324.z;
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
