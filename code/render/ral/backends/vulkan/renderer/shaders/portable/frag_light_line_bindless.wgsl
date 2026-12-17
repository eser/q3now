enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    lightPos: vec4<f32>,
    lightColor: vec4<f32>,
    lightVector: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 30>,
    packed_indices: array<vec4<u32>, 3>,
    _pad_worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(3) override alpha_to_coverage: i32 = 0i;
override override_type_6_: bool = (alpha_to_coverage != 0i);
@id(0) override alpha_test_func: i32 = 0i;
override override_type_6_1: bool = (alpha_test_func == 1i);
override override_type_6_2: bool = (alpha_test_func == 2i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_6_3: bool = (alpha_test_func == 3i);
override override_type_6_4: bool = (alpha_test_func == 1i);
override override_type_6_5: bool = (alpha_test_func == 2i);
override override_type_6_6: bool = (alpha_test_func == 3i);
@id(5) override abs_light: i32 = 0i;
override override_type_6_7: bool = (abs_light != 0i);

@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> L_1: vec4<f32>;
var<private> V_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e79 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e79 + 0.5f));
    let _e84 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e86 = fogType;
    let _e89 = fogType;
    return (((_e84 > 0.5f) && (_e86 >= 1i)) && (_e89 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e79 = wired_advanced_fog_enabled_u0028_();
    if !(_e79) {
        return 0f;
    }
    let _e82 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e82, 0.000001f));
    let _e87 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e87 + 0.5f));
    let _e90 = fogType_1;
    if (_e90 == 1i) {
        let _e94 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e94 <= 0f) {
            return 0f;
        }
        let _e96 = viewDepth;
        let _e99 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e96 / _e99), 0f, 1f);
    }
    let _e104 = unnamed.advancedFogColorDensity[3u];
    let _e106 = viewDepth;
    opticalDepth = (max(_e104, 0f) * _e106);
    let _e108 = fogType_1;
    if (_e108 == 2i) {
        let _e110 = opticalDepth;
        return clamp((1f - exp(-(_e110))), 0f, 1f);
    }
    let _e115 = opticalDepth;
    let _e116 = opticalDepth;
    return clamp((1f - exp(-((_e115 * _e116)))), 0f, 1f);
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

    let _e99 = (*tag);
    bits = (u32(-(_e99)) - 1u);
    let _e103 = bits;
    inner = (f32((_e103 & 63u)) / 63f);
    let _e107 = bits;
    outer = (f32(((_e107 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e113 = bits;
    fill = (f32(((_e113 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e119 = bits;
    curve = ((_e119 >> bitcast<u32>(16u)) & 3u);
    let _e123 = bits;
    cookie = ((_e123 >> bitcast<u32>(18u)) & 3u);
    let _e127 = bits;
    bounce = (f32(((_e127 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e133 = (*toLight);
    let _e135 = (*axis);
    cosine = dot(-(_e133), _e135);
    let _e137 = outer;
    let _e138 = inner;
    let _e139 = cosine;
    cone = smoothstep(_e137, _e138, _e139);
    let _e141 = cookie;
    let _e143 = cone;
    if ((_e141 != 0u) && (_e143 > 0f)) {
        let _e147 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e147) < 0.99f)));
        let _e152 = up;
        let _e153 = (*axis);
        right = normalize(cross(_e152, _e153));
        let _e156 = (*toLight);
        let _e157 = right;
        let _e159 = (*toLight);
        let _e160 = (*axis);
        let _e161 = right;
        let _e165 = cosine;
        uv = (vec2<f32>(dot(_e156, _e157), dot(_e159, cross(_e160, _e161))) / vec2(max(_e165, 0.05f)));
        let _e169 = cookie;
        if (_e169 == 1u) {
            let _e172 = uv[0u];
            let _e175 = uv[1u];
            local = min(abs(_e172), abs(_e175));
        } else {
            let _e178 = cookie;
            if (_e178 == 2u) {
                let _e180 = uv;
                let _e181 = uv;
                local_1 = abs((dot(_e180, _e181) - 0.24f));
            } else {
                let _e186 = uv[0u];
                local_1 = abs((abs(_e186) - 0.32f));
            }
            let _e190 = local_1;
            local = _e190;
        }
        let _e191 = local;
        pattern = _e191;
        let _e192 = pattern;
        let _e196 = cone;
        cone = (_e196 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e192))));
    }
    let _e198 = (*distance2_);
    edge = max((1f - _e198), 0f);
    let _e201 = curve;
    if (_e201 == 0u) {
        let _e203 = edge;
        local_2 = _e203;
    } else {
        let _e204 = curve;
        if (_e204 == 1u) {
            let _e206 = edge;
            let _e207 = edge;
            local_3 = (_e206 * _e207);
        } else {
            let _e209 = edge;
            let _e210 = edge;
            let _e212 = curve;
            let _e215 = (*distance2_);
            local_3 = ((_e209 * _e210) / (1f + (select(12f, 4f, (_e212 == 2u)) * _e215)));
        }
        let _e219 = local_3;
        local_2 = _e219;
    }
    let _e220 = local_2;
    radial = _e220;
    let _e221 = radial;
    let _e222 = fill;
    let _e223 = cone;
    let _e226 = bounce;
    let _e227 = edge;
    let _e229 = edge;
    return vec2<f32>((_e221 * mix(_e222, 1f, _e223)), ((_e226 * _e227) * _e229));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e88 = unnamed.packed_indices[0i][0u];
    let _e94 = unnamed.packed_indices[0i][0u];
    let _e99 = textureDimensions(wired_bindless_images[(_e88 & 4095u)], 0i);
    ts = vec2<i32>(_e99);
    let _e102 = (*tc)[0u];
    let _e104 = ts[0u];
    let _e107 = dpdx((_e102 * f32(_e104)));
    dx = max(abs(_e107), 0.001f);
    let _e111 = (*tc)[1u];
    let _e113 = ts[1u];
    let _e116 = dpdy((_e111 * f32(_e113)));
    dy = max(abs(_e116), 0.001f);
    let _e119 = dx;
    let _e120 = dy;
    dxy = max(_e119, _e120);
    let _e122 = dxy;
    scale = max((1f / _e122), 1f);
    let _e125 = (*threshold);
    let _e126 = (*alpha);
    let _e127 = (*threshold);
    let _e129 = scale;
    ac = (_e125 + ((_e126 - _e127) * _e129));
    let _e132 = ac;
    return _e132;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e80 = (*c);
    (*c) = max(_e80, vec3<f32>(0f, 0f, 0f));
    let _e82 = (*c);
    cutoff = (_e82 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e84 = (*c);
    lo = (_e84 / vec3(12.92f));
    let _e87 = (*c);
    hi = pow(((_e87 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e92 = hi;
    let _e93 = lo;
    let _e94 = cutoff;
    return mix(_e92, _e93, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e94));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;

    let _e81 = (*role);
    let _e83 = (*role);
    let _e88 = unnamed.packed_indices[(_e81 / 4u)][(_e83 % 4u)];
    let _e91 = (*role);
    let _e93 = (*role);
    let _e98 = unnamed.packed_indices[(_e91 / 4u)][(_e93 % 4u)];
    let _e103 = (*uv_1);
    let _e104 = textureSample(wired_bindless_images[(_e88 & 4095u)], wired_bindless_samplers[((_e98 >> bitcast<u32>(12i)) & 255u)], _e103);
    c_1 = _e104;
    let _e105 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e105))) != 0i) {
        let _e110 = c_1;
        return _e110;
    }
    let _e111 = c_1;
    param = _e111.xyz;
    let _e113 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_1[0u] = _e113.x;
    c_1[1u] = _e113.y;
    c_1[2u] = _e113.z;
    let _e120 = c_1;
    return _e120;
}

fn main_1() {
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_1: u32;
    var param_2: vec2<f32>;
    var param_3: i32;
    var param_4: f32;
    var param_5: f32;
    var param_6: vec2<f32>;
    var param_7: f32;
    var param_8: f32;
    var param_9: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var scale_1: f32;
    var local_4: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_10: f32;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;
    var param_13: f32;
    var intens: vec3<f32>;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;

    let _e106 = frag_tex_coord_1;
    parallax_tc = _e106;
    let _e107 = N_1;
    Np = _e107;
    param_1 = 0u;
    let _e108 = parallax_tc;
    param_2 = _e108;
    param_3 = 0i;
    let _e109 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_1), (&param_2), (&param_3));
    base = _e109;
    if override_type_6_ {
        if override_type_6_1 {
            let _e111 = base[3u];
            base[3u] = select(0f, 1f, (_e111 > 0f));
        } else {
            if override_type_6_2 {
                let _e116 = base[3u];
                param_4 = alpha_test_value;
                param_5 = (1f - _e116);
                let _e118 = frag_tex_coord_1;
                param_6 = _e118;
                let _e119 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_4), (&param_5), (&param_6));
                base[3u] = _e119;
            } else {
                if override_type_6_3 {
                    param_7 = alpha_test_value;
                    let _e122 = base[3u];
                    param_8 = _e122;
                    let _e123 = frag_tex_coord_1;
                    param_9 = _e123;
                    let _e124 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_7), (&param_8), (&param_9));
                    base[3u] = _e124;
                }
            }
        }
    } else {
        if override_type_6_4 {
            let _e127 = base[3u];
            if (_e127 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e130 = base[3u];
                if (_e130 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_6_6 {
                    let _e133 = base[3u];
                    if (_e133 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e136 = unnamed.lightColor;
    lightColorRadius = _e136;
    let _e139 = unnamed.lightVector[3u];
    if (_e139 < 0f) {
        local_4 = 0f;
    } else {
        let _e141 = L_1;
        let _e145 = unnamed.lightVector;
        let _e150 = unnamed.lightVector[3u];
        local_4 = clamp((dot(-(_e141.xyz), _e145.xyz) * _e150), 0f, 1f);
    }
    let _e153 = local_4;
    scale_1 = _e153;
    let _e155 = unnamed.lightVector;
    let _e156 = scale_1;
    let _e158 = L_1;
    LL = ((_e155 * _e156) + _e158);
    let _e160 = LL;
    nL = normalize(_e160.xyz);
    let _e163 = V_1;
    nV = normalize(_e163.xyz);
    let _e166 = LL;
    let _e168 = LL;
    let _e172 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e166.xyz, _e168.xyz) * _e172));
    let _e175 = intensFactor;
    if (_e175 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e179 = unnamed.lightVector[3u];
    if (_e179 < 0f) {
        let _e181 = intensFactor;
        let _e185 = unnamed.lightVector[3u];
        param_10 = _e185;
        let _e187 = unnamed.lightVector;
        param_11 = _e187.xyz;
        let _e189 = nL;
        param_12 = _e189;
        param_13 = (1f - _e181);
        let _e190 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_10), (&param_11), (&param_12), (&param_13));
        weights = _e190;
        let _e192 = weights[0u];
        intensFactor = _e192;
        let _e194 = weights[1u];
        spill = _e194;
    }
    let _e195 = lightColorRadius;
    let _e197 = intensFactor;
    intens = (_e195.xyz * _e197);
    let _e199 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e199;
    let _e200 = fogAmount;
    let _e202 = base;
    let _e204 = (_e202.xyz * (1f - _e200));
    base[0u] = _e204.x;
    base[1u] = _e204.y;
    base[2u] = _e204.z;
    let _e211 = Np;
    let _e212 = nL;
    diffuse = dot(_e211, _e212);
    let _e214 = Np;
    let _e215 = nL;
    let _e216 = nV;
    specFactor = dot(_e214, normalize((_e215 + _e216)));
    if override_type_6_7 {
        let _e220 = diffuse;
        let _e221 = Np;
        let _e222 = nV;
        if ((_e220 * dot(_e221, _e222)) <= 0f) {
            discard;
        }
        let _e226 = diffuse;
        diffuse = abs(_e226);
        let _e228 = specFactor;
        specFactor = abs(_e228);
    } else {
        let _e230 = diffuse;
        diffuse = max(_e230, 0f);
        let _e232 = specFactor;
        specFactor = max(_e232, 0f);
    }
    let _e234 = specFactor;
    let _e238 = base;
    spec = ((vec4((pow(_e234, 10f) * 0.25f)) * _e238) * 0.8f);
    let _e241 = base;
    let _e242 = diffuse;
    let _e245 = spec;
    let _e247 = intens;
    out_color = (((_e241 * vec4(_e242)) + _e245) * vec4<f32>(_e247.x, _e247.y, _e247.z, 1f));
    let _e253 = base;
    let _e255 = lightColorRadius;
    let _e258 = spill;
    let _e260 = out_color;
    let _e262 = (_e260.xyz + ((_e253.xyz * _e255.xyz) * _e258));
    out_color[0u] = _e262.x;
    out_color[1u] = _e262.y;
    out_color[2u] = _e262.z;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(2) L: vec4<f32>, @location(3) V: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    L_1 = L;
    V_1 = V;
    main_1();
    let _e11 = out_color;
    return _e11;
}
