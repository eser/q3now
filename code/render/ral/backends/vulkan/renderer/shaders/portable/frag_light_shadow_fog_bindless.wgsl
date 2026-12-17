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

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_101_: bool;
    var phi_108_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e85 = c;
        if (_e85 < 3i) {
            let _e87 = c;
            let _e90 = unnamed.cascadeMVP[_e87];
            let _e91 = (*worldPos);
            p = (_e90 * vec4<f32>(_e91.x, _e91.y, _e91.z, 1f)).xyz;
            let _e99 = p[0u];
            let _e102 = p[1u];
            let _e105 = (max(abs(_e99), abs(_e102)) >= 0.99f);
            phi_101_ = _e105;
            if !(_e105) {
                let _e108 = p[2u];
                phi_101_ = (_e108 <= 0f);
            }
            let _e111 = phi_101_;
            phi_108_ = _e111;
            if !(_e111) {
                let _e114 = p[2u];
                phi_108_ = (_e114 >= 1f);
            }
            let _e117 = phi_108_;
            if _e117 {
                continue;
            }
            let _e118 = c;
            (*outCascade) = _e118;
            let _e119 = p;
            let _e124 = vec2<i32>(((_e119.xy * 128f) + vec2(128f)));
            let _e125 = c;
            xy = vec3<i32>(_e124.x, _e124.y, _e125);
            let _e130 = p[2u];
            let _e131 = c;
            let _e132 = c;
            z = (_e130 - ((1.5f + (f32((_e131 * _e132)) * 2f)) / 8192f));
            let _e139 = xy;
            let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
            let _e147 = z;
            world = select(1f, 0.88f, (_e145.x < _e147));
            let _e150 = xy;
            let _e151 = (_e150 + vec3<i32>(256i, 0i, 0i));
            let _e157 = textureLoad(shadowMap, vec2<i32>(_e151.x, _e151.y), i32(_e151.z), 0i);
            let _e159 = z;
            model = select(1f, 0.48f, (_e157.x < _e159));
            let _e162 = world;
            let _e163 = model;
            return (_e162 * _e163);
        } else {
            break;
        }
        continuing {
            let _e165 = c;
            c = (_e165 + 1i);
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

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e80 = (*c_1);
    (*c_1) = max(_e80, vec3<f32>(0f, 0f, 0f));
    let _e82 = (*c_1);
    cutoff = (_e82 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e84 = (*c_1);
    lo = (_e84 / vec3(12.92f));
    let _e87 = (*c_1);
    hi = pow(((_e87 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e92 = hi;
    let _e93 = lo;
    let _e94 = cutoff;
    return mix(_e92, _e93, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e94));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;

    let _e81 = (*role);
    let _e83 = (*role);
    let _e88 = unnamed.packed_indices[(_e81 / 4u)][(_e83 % 4u)];
    let _e91 = (*role);
    let _e93 = (*role);
    let _e98 = unnamed.packed_indices[(_e91 / 4u)][(_e93 % 4u)];
    let _e103 = (*uv);
    let _e104 = textureSample(wired_bindless_images[(_e88 & 4095u)], wired_bindless_samplers[((_e98 >> bitcast<u32>(12i)) & 255u)], _e103);
    c_2 = _e104;
    let _e105 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e105))) != 0i) {
        let _e110 = c_2;
        return _e110;
    }
    let _e111 = c_2;
    param = _e111.xyz;
    let _e113 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_2[0u] = _e113.x;
    c_2[1u] = _e113.y;
    c_2[2u] = _e113.z;
    let _e120 = c_2;
    return _e120;
}

fn main_1() {
    var fog: vec4<f32>;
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
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_10: vec3<f32>;
    var param_11: f32;
    var param_12: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local: vec3<f32>;
    var local_1: vec3<f32>;

    let _e108 = unnamed.packed_indices[0i][1u];
    let _e114 = unnamed.packed_indices[0i][1u];
    let _e119 = fog_tex_coord_1;
    let _e120 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    fog = _e120;
    let _e121 = frag_tex_coord_1;
    parallax_tc = _e121;
    let _e122 = N_1;
    Np = _e122;
    param_1 = 0u;
    let _e123 = parallax_tc;
    param_2 = _e123;
    param_3 = 0i;
    let _e124 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_1), (&param_2), (&param_3));
    base = _e124;
    if override_type_8_ {
        if override_type_8_1 {
            let _e126 = base[3u];
            base[3u] = select(0f, 1f, (_e126 > 0f));
        } else {
            if override_type_8_2 {
                let _e131 = base[3u];
                param_4 = alpha_test_value;
                param_5 = (1f - _e131);
                let _e133 = frag_tex_coord_1;
                param_6 = _e133;
                let _e134 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_4), (&param_5), (&param_6));
                base[3u] = _e134;
            } else {
                if override_type_8_3 {
                    param_7 = alpha_test_value;
                    let _e137 = base[3u];
                    param_8 = _e137;
                    let _e138 = frag_tex_coord_1;
                    param_9 = _e138;
                    let _e139 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_7), (&param_8), (&param_9));
                    base[3u] = _e139;
                }
            }
        }
    } else {
        if override_type_8_4 {
            let _e142 = base[3u];
            if (_e142 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_5 {
                let _e145 = base[3u];
                if (_e145 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_6 {
                    let _e148 = base[3u];
                    if (_e148 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e151 = unnamed.lightColor;
    lightColorRadius = _e151;
    let _e152 = L_1;
    nL = normalize(_e152.xyz);
    let _e155 = V_1;
    nV = normalize(_e155.xyz);
    let _e158 = L_1;
    let _e160 = L_1;
    let _e164 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e158.xyz, _e160.xyz) * _e164));
    let _e167 = intensFactor;
    if (_e167 <= 0f) {
        discard;
    }
    let _e169 = lightColorRadius;
    let _e171 = intensFactor;
    intens = (_e169.xyz * _e171);
    dbgCascade = 0i;
    let _e173 = shadowData_1;
    param_10 = _e173.xyz;
    let _e176 = shadowData_1[3u];
    param_11 = _e176;
    let _e177 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    let _e178 = param_12;
    dbgCascade = _e178;
    let _e179 = intens;
    intens = (_e179 * _e177);
    let _e181 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e181;
    let _e182 = wired_advanced_fog_enabled_u0028_();
    if !(_e182) {
        let _e185 = fog[3u];
        fogAmount = _e185;
    }
    let _e186 = fogAmount;
    let _e188 = base;
    let _e190 = (_e188.xyz * (1f - _e186));
    base[0u] = _e190.x;
    base[1u] = _e190.y;
    base[2u] = _e190.z;
    let _e197 = Np;
    let _e198 = nL;
    diffuse = dot(_e197, _e198);
    let _e200 = Np;
    let _e201 = nL;
    let _e202 = nV;
    specFactor = dot(_e200, normalize((_e201 + _e202)));
    if override_type_8_7 {
        let _e206 = diffuse;
        let _e207 = Np;
        let _e208 = nV;
        if ((_e206 * dot(_e207, _e208)) <= 0f) {
            discard;
        }
        let _e212 = diffuse;
        diffuse = abs(_e212);
        let _e214 = specFactor;
        specFactor = abs(_e214);
    } else {
        let _e216 = diffuse;
        diffuse = max(_e216, 0f);
        let _e218 = specFactor;
        specFactor = max(_e218, 0f);
    }
    let _e220 = specFactor;
    let _e224 = base;
    spec = ((vec4((pow(_e220, 10f) * 0.25f)) * _e224) * 0.8f);
    let _e227 = base;
    let _e228 = diffuse;
    let _e231 = spec;
    let _e233 = intens;
    out_color = (((_e227 * vec4(_e228)) + _e231) * vec4<f32>(_e233.x, _e233.y, _e233.z, 1f));
    let _e241 = unnamed.eyePos[3u];
    if (_e241 > 0.5f) {
        let _e243 = dbgCascade;
        if (_e243 == 0i) {
            local = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e245 = dbgCascade;
            if (_e245 == 1i) {
                local_1 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e247 = dbgCascade;
                local_1 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e247 == 2i)));
            }
            let _e251 = local_1;
            local = _e251;
        }
        let _e252 = local;
        tint = _e252;
        let _e253 = tint;
        let _e254 = out_color;
        let _e256 = (_e254.xyz * _e253);
        out_color[0u] = _e256.x;
        out_color[1u] = _e256.y;
        out_color[2u] = _e256.z;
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
