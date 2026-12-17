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

    let _e80 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e80 + 0.5f));
    let _e85 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e87 = fogType;
    let _e90 = fogType;
    return (((_e85 > 0.5f) && (_e87 >= 1i)) && (_e90 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e80 = wired_advanced_fog_enabled_u0028_();
    if !(_e80) {
        return 0f;
    }
    let _e83 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e83, 0.000001f));
    let _e88 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e88 + 0.5f));
    let _e91 = fogType_1;
    if (_e91 == 1i) {
        let _e95 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e95 <= 0f) {
            return 0f;
        }
        let _e97 = viewDepth;
        let _e100 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e97 / _e100), 0f, 1f);
    }
    let _e105 = unnamed.advancedFogColorDensity[3u];
    let _e107 = viewDepth;
    opticalDepth = (max(_e105, 0f) * _e107);
    let _e109 = fogType_1;
    if (_e109 == 2i) {
        let _e111 = opticalDepth;
        return clamp((1f - exp(-(_e111))), 0f, 1f);
    }
    let _e116 = opticalDepth;
    let _e117 = opticalDepth;
    return clamp((1f - exp(-((_e116 * _e117)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_102_: bool;
    var phi_109_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e86 = c;
        if (_e86 < 3i) {
            let _e88 = c;
            let _e91 = unnamed.cascadeMVP[_e88];
            let _e92 = (*worldPos);
            p = (_e91 * vec4<f32>(_e92.x, _e92.y, _e92.z, 1f)).xyz;
            let _e100 = p[0u];
            let _e103 = p[1u];
            let _e106 = (max(abs(_e100), abs(_e103)) >= 0.99f);
            phi_102_ = _e106;
            if !(_e106) {
                let _e109 = p[2u];
                phi_102_ = (_e109 <= 0f);
            }
            let _e112 = phi_102_;
            phi_109_ = _e112;
            if !(_e112) {
                let _e115 = p[2u];
                phi_109_ = (_e115 >= 1f);
            }
            let _e118 = phi_109_;
            if _e118 {
                continue;
            }
            let _e119 = c;
            (*outCascade) = _e119;
            let _e120 = p;
            let _e125 = vec2<i32>(((_e120.xy * 128f) + vec2(128f)));
            let _e126 = c;
            xy = vec3<i32>(_e125.x, _e125.y, _e126);
            let _e131 = p[2u];
            let _e132 = c;
            let _e133 = c;
            z = (_e131 - ((1.5f + (f32((_e132 * _e133)) * 2f)) / 8192f));
            let _e140 = xy;
            let _e146 = textureLoad(shadowMap, vec2<i32>(_e140.x, _e140.y), i32(_e140.z), 0i);
            let _e148 = z;
            world = select(1f, 0.88f, (_e146.x < _e148));
            let _e151 = xy;
            let _e152 = (_e151 + vec3<i32>(256i, 0i, 0i));
            let _e158 = textureLoad(shadowMap, vec2<i32>(_e152.x, _e152.y), i32(_e152.z), 0i);
            let _e160 = z;
            model = select(1f, 0.48f, (_e158.x < _e160));
            let _e163 = world;
            let _e164 = model;
            return (_e163 * _e164);
        } else {
            break;
        }
        continuing {
            let _e166 = c;
            c = (_e166 + 1i);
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

    let _e89 = unnamed.packed_indices[0i][0u];
    let _e95 = unnamed.packed_indices[0i][0u];
    let _e100 = textureDimensions(wired_bindless_images[(_e89 & 4095u)], 0i);
    ts = vec2<i32>(_e100);
    let _e103 = (*tc)[0u];
    let _e105 = ts[0u];
    let _e108 = dpdx((_e103 * f32(_e105)));
    dx = max(abs(_e108), 0.001f);
    let _e112 = (*tc)[1u];
    let _e114 = ts[1u];
    let _e117 = dpdy((_e112 * f32(_e114)));
    dy = max(abs(_e117), 0.001f);
    let _e120 = dx;
    let _e121 = dy;
    dxy = max(_e120, _e121);
    let _e123 = dxy;
    scale = max((1f / _e123), 1f);
    let _e126 = (*threshold);
    let _e127 = (*alpha);
    let _e128 = (*threshold);
    let _e130 = scale;
    ac = (_e126 + ((_e127 - _e128) * _e130));
    let _e133 = ac;
    return _e133;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e81 = (*c_1);
    (*c_1) = max(_e81, vec3<f32>(0f, 0f, 0f));
    let _e83 = (*c_1);
    cutoff = (_e83 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e85 = (*c_1);
    lo = (_e85 / vec3(12.92f));
    let _e88 = (*c_1);
    hi = pow(((_e88 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e93 = hi;
    let _e94 = lo;
    let _e95 = cutoff;
    return mix(_e93, _e94, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e95));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;

    let _e82 = (*role);
    let _e84 = (*role);
    let _e89 = unnamed.packed_indices[(_e82 / 4u)][(_e84 % 4u)];
    let _e92 = (*role);
    let _e94 = (*role);
    let _e99 = unnamed.packed_indices[(_e92 / 4u)][(_e94 % 4u)];
    let _e104 = (*uv);
    let _e105 = textureSample(wired_bindless_images[(_e89 & 4095u)], wired_bindless_samplers[((_e99 >> bitcast<u32>(12i)) & 255u)], _e104);
    c_2 = _e105;
    let _e106 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e106))) != 0i) {
        let _e111 = c_2;
        return _e111;
    }
    let _e112 = c_2;
    param = _e112.xyz;
    let _e114 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_2[0u] = _e114.x;
    c_2[1u] = _e114.y;
    c_2[2u] = _e114.z;
    let _e121 = c_2;
    return _e121;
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

    let _e105 = frag_tex_coord_1;
    parallax_tc = _e105;
    let _e106 = N_1;
    Np = _e106;
    param_1 = 0u;
    let _e107 = parallax_tc;
    param_2 = _e107;
    param_3 = 0i;
    let _e108 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_1), (&param_2), (&param_3));
    base = _e108;
    if override_type_8_ {
        if override_type_8_1 {
            let _e110 = base[3u];
            base[3u] = select(0f, 1f, (_e110 > 0f));
        } else {
            if override_type_8_2 {
                let _e115 = base[3u];
                param_4 = alpha_test_value;
                param_5 = (1f - _e115);
                let _e117 = frag_tex_coord_1;
                param_6 = _e117;
                let _e118 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_4), (&param_5), (&param_6));
                base[3u] = _e118;
            } else {
                if override_type_8_3 {
                    param_7 = alpha_test_value;
                    let _e121 = base[3u];
                    param_8 = _e121;
                    let _e122 = frag_tex_coord_1;
                    param_9 = _e122;
                    let _e123 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_7), (&param_8), (&param_9));
                    base[3u] = _e123;
                }
            }
        }
    } else {
        if override_type_8_4 {
            let _e126 = base[3u];
            if (_e126 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_5 {
                let _e129 = base[3u];
                if (_e129 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_6 {
                    let _e132 = base[3u];
                    if (_e132 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e135 = unnamed.lightColor;
    lightColorRadius = _e135;
    let _e136 = L_1;
    nL = normalize(_e136.xyz);
    let _e139 = V_1;
    nV = normalize(_e139.xyz);
    let _e142 = L_1;
    let _e144 = L_1;
    let _e148 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e142.xyz, _e144.xyz) * _e148));
    let _e151 = intensFactor;
    if (_e151 <= 0f) {
        discard;
    }
    let _e153 = lightColorRadius;
    let _e155 = intensFactor;
    intens = (_e153.xyz * _e155);
    dbgCascade = 0i;
    let _e157 = shadowData_1;
    param_10 = _e157.xyz;
    let _e160 = shadowData_1[3u];
    param_11 = _e160;
    let _e161 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    let _e162 = param_12;
    dbgCascade = _e162;
    let _e163 = intens;
    intens = (_e163 * _e161);
    let _e165 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e165;
    let _e166 = fogAmount;
    let _e168 = base;
    let _e170 = (_e168.xyz * (1f - _e166));
    base[0u] = _e170.x;
    base[1u] = _e170.y;
    base[2u] = _e170.z;
    let _e177 = Np;
    let _e178 = nL;
    diffuse = dot(_e177, _e178);
    let _e180 = Np;
    let _e181 = nL;
    let _e182 = nV;
    specFactor = dot(_e180, normalize((_e181 + _e182)));
    if override_type_8_7 {
        let _e186 = diffuse;
        let _e187 = Np;
        let _e188 = nV;
        if ((_e186 * dot(_e187, _e188)) <= 0f) {
            discard;
        }
        let _e192 = diffuse;
        diffuse = abs(_e192);
        let _e194 = specFactor;
        specFactor = abs(_e194);
    } else {
        let _e196 = diffuse;
        diffuse = max(_e196, 0f);
        let _e198 = specFactor;
        specFactor = max(_e198, 0f);
    }
    let _e200 = specFactor;
    let _e204 = base;
    spec = ((vec4((pow(_e200, 10f) * 0.25f)) * _e204) * 0.8f);
    let _e207 = base;
    let _e208 = diffuse;
    let _e211 = spec;
    let _e213 = intens;
    out_color = (((_e207 * vec4(_e208)) + _e211) * vec4<f32>(_e213.x, _e213.y, _e213.z, 1f));
    let _e221 = unnamed.eyePos[3u];
    if (_e221 > 0.5f) {
        let _e223 = dbgCascade;
        if (_e223 == 0i) {
            local = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e225 = dbgCascade;
            if (_e225 == 1i) {
                local_1 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e227 = dbgCascade;
                local_1 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e227 == 2i)));
            }
            let _e231 = local_1;
            local = _e231;
        }
        let _e232 = local;
        tint = _e232;
        let _e233 = tint;
        let _e234 = out_color;
        let _e236 = (_e234.xyz * _e233);
        out_color[0u] = _e236.x;
        out_color[1u] = _e236.y;
        out_color[2u] = _e236.z;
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
