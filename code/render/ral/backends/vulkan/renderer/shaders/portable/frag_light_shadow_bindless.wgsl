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

    let _e83 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e83 + 0.5f));
    let _e88 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e90 = fogType;
    let _e93 = fogType;
    return (((_e88 > 0.5f) && (_e90 >= 1i)) && (_e93 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e83 = wired_advanced_fog_enabled_u0028_();
    if !(_e83) {
        return 0f;
    }
    let _e86 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e86, 0.000001f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e91 + 0.5f));
    let _e94 = fogType_1;
    if (_e94 == 1i) {
        let _e98 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e98 <= 0f) {
            return 0f;
        }
        let _e100 = viewDepth;
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e100 / _e103), 0f, 1f);
    }
    let _e108 = unnamed.advancedFogColorDensity[3u];
    let _e110 = viewDepth;
    opticalDepth = (max(_e108, 0f) * _e110);
    let _e112 = fogType_1;
    if (_e112 == 2i) {
        let _e114 = opticalDepth;
        return clamp((1f - exp(-(_e114))), 0f, 1f);
    }
    let _e119 = opticalDepth;
    let _e120 = opticalDepth;
    return clamp((1f - exp(-((_e119 * _e120)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_77_: bool;

    let _e87 = (*receiver);
    let _e88 = (*bias);
    z = (_e87 - _e88);
    let _e90 = (*worldDepth);
    let _e91 = z;
    world = select(1f, 0.88f, (_e90 < _e91));
    let _e94 = (*modelDepth);
    let _e95 = z;
    let _e96 = (_e94 >= _e95);
    phi_77_ = _e96;
    if !(_e96) {
        let _e98 = (*worldDepth);
        let _e99 = (*modelDepth);
        let _e101 = (*worldDepth);
        let _e102 = z;
        phi_77_ = ((_e98 > _e99) && (_e101 < _e102));
    }
    let _e106 = phi_77_;
    if _e106 {
        let _e107 = world;
        return _e107;
    }
    let _e108 = (*receiver);
    let _e109 = (*modelDepth);
    gap = ((_e108 - _e109) * 8192f);
    let _e112 = world;
    let _e113 = gap;
    return (_e112 * (0.48f + (0.52f * smoothstep(80f, 112f, _e113))));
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
    var phi_155_: bool;
    var phi_162_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e92 = c;
        if (_e92 < 3i) {
            let _e94 = c;
            let _e97 = unnamed.cascadeMVP[_e94];
            let _e98 = (*worldPos);
            p = (_e97 * vec4<f32>(_e98.x, _e98.y, _e98.z, 1f)).xyz;
            let _e106 = p[0u];
            let _e109 = p[1u];
            let _e112 = (max(abs(_e106), abs(_e109)) >= 0.99f);
            phi_155_ = _e112;
            if !(_e112) {
                let _e115 = p[2u];
                phi_155_ = (_e115 <= 0f);
            }
            let _e118 = phi_155_;
            phi_162_ = _e118;
            if !(_e118) {
                let _e121 = p[2u];
                phi_162_ = (_e121 >= 1f);
            }
            let _e124 = phi_162_;
            if _e124 {
                continue;
            }
            let _e125 = c;
            (*outCascade) = _e125;
            let _e126 = p;
            let _e131 = vec2<i32>(((_e126.xy * 128f) + vec2(128f)));
            let _e132 = c;
            xy = vec3<i32>(_e131.x, _e131.y, _e132);
            let _e136 = xy;
            let _e142 = textureLoad(shadowMap, vec2<i32>(_e136.x, _e136.y), i32(_e136.z), 0i);
            world_1 = _e142.x;
            let _e144 = xy;
            let _e145 = (_e144 + vec3<i32>(256i, 0i, 0i));
            let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
            model = _e151.x;
            let _e153 = c;
            let _e154 = c;
            let _e160 = world_1;
            param = _e160;
            let _e161 = model;
            param_1 = _e161;
            let _e163 = p[2u];
            param_2 = _e163;
            param_3 = ((1.5f + (f32((_e153 * _e154)) * 2f)) / 8192f);
            let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e164;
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

    let _e92 = unnamed.packed_indices[0i][0u];
    let _e98 = unnamed.packed_indices[0i][0u];
    let _e103 = textureDimensions(wired_bindless_images[(_e92 & 4095u)], 0i);
    ts = vec2<i32>(_e103);
    let _e106 = (*tc)[0u];
    let _e108 = ts[0u];
    let _e111 = dpdx((_e106 * f32(_e108)));
    dx = max(abs(_e111), 0.001f);
    let _e115 = (*tc)[1u];
    let _e117 = ts[1u];
    let _e120 = dpdy((_e115 * f32(_e117)));
    dy = max(abs(_e120), 0.001f);
    let _e123 = dx;
    let _e124 = dy;
    dxy = max(_e123, _e124);
    let _e126 = dxy;
    scale = max((1f / _e126), 1f);
    let _e129 = (*threshold);
    let _e130 = (*alpha);
    let _e131 = (*threshold);
    let _e133 = scale;
    ac = (_e129 + ((_e130 - _e131) * _e133));
    let _e136 = ac;
    return _e136;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e84 = (*c_1);
    (*c_1) = max(_e84, vec3<f32>(0f, 0f, 0f));
    let _e86 = (*c_1);
    cutoff = (_e86 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e88 = (*c_1);
    lo = (_e88 / vec3(12.92f));
    let _e91 = (*c_1);
    hi = pow(((_e91 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e96 = hi;
    let _e97 = lo;
    let _e98 = cutoff;
    return mix(_e96, _e97, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e98));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_4: vec3<f32>;

    let _e85 = (*role);
    let _e87 = (*role);
    let _e92 = unnamed.packed_indices[(_e85 / 4u)][(_e87 % 4u)];
    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e107 = (*uv);
    let _e108 = textureSample(wired_bindless_images[(_e92 & 4095u)], wired_bindless_samplers[((_e102 >> bitcast<u32>(12i)) & 255u)], _e107);
    c_2 = _e108;
    let _e109 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e109))) != 0i) {
        let _e114 = c_2;
        return _e114;
    }
    let _e115 = c_2;
    param_4 = _e115.xyz;
    let _e117 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    c_2[0u] = _e117.x;
    c_2[1u] = _e117.y;
    c_2[2u] = _e117.z;
    let _e124 = c_2;
    return _e124;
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
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var intens: vec3<f32>;
    var dbgCascade: i32;
    var param_14: vec3<f32>;
    var param_15: f32;
    var param_16: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local: vec3<f32>;
    var local_1: vec3<f32>;

    let _e108 = frag_tex_coord_1;
    parallax_tc = _e108;
    let _e109 = N_1;
    Np = _e109;
    param_5 = 0u;
    let _e110 = parallax_tc;
    param_6 = _e110;
    param_7 = 0i;
    let _e111 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    base = _e111;
    if override_type_8_ {
        if override_type_8_1 {
            let _e113 = base[3u];
            base[3u] = select(0f, 1f, (_e113 > 0f));
        } else {
            if override_type_8_2 {
                let _e118 = base[3u];
                param_8 = alpha_test_value;
                param_9 = (1f - _e118);
                let _e120 = frag_tex_coord_1;
                param_10 = _e120;
                let _e121 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_8), (&param_9), (&param_10));
                base[3u] = _e121;
            } else {
                if override_type_8_3 {
                    param_11 = alpha_test_value;
                    let _e124 = base[3u];
                    param_12 = _e124;
                    let _e125 = frag_tex_coord_1;
                    param_13 = _e125;
                    let _e126 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_11), (&param_12), (&param_13));
                    base[3u] = _e126;
                }
            }
        }
    } else {
        if override_type_8_4 {
            let _e129 = base[3u];
            if (_e129 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_5 {
                let _e132 = base[3u];
                if (_e132 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_6 {
                    let _e135 = base[3u];
                    if (_e135 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e138 = unnamed.lightColor;
    lightColorRadius = _e138;
    let _e139 = L_1;
    nL = normalize(_e139.xyz);
    let _e142 = V_1;
    nV = normalize(_e142.xyz);
    let _e145 = L_1;
    let _e147 = L_1;
    let _e151 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e145.xyz, _e147.xyz) * _e151));
    let _e154 = intensFactor;
    if (_e154 <= 0f) {
        discard;
    }
    let _e156 = lightColorRadius;
    let _e158 = intensFactor;
    intens = (_e156.xyz * _e158);
    dbgCascade = 0i;
    let _e160 = shadowData_1;
    param_14 = _e160.xyz;
    let _e163 = shadowData_1[3u];
    param_15 = _e163;
    let _e164 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    let _e165 = param_16;
    dbgCascade = _e165;
    let _e166 = intens;
    intens = (_e166 * _e164);
    let _e168 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e168;
    let _e169 = fogAmount;
    let _e171 = base;
    let _e173 = (_e171.xyz * (1f - _e169));
    base[0u] = _e173.x;
    base[1u] = _e173.y;
    base[2u] = _e173.z;
    let _e180 = Np;
    let _e181 = nL;
    diffuse = dot(_e180, _e181);
    let _e183 = Np;
    let _e184 = nL;
    let _e185 = nV;
    specFactor = dot(_e183, normalize((_e184 + _e185)));
    if override_type_8_7 {
        let _e189 = diffuse;
        let _e190 = Np;
        let _e191 = nV;
        if ((_e189 * dot(_e190, _e191)) <= 0f) {
            discard;
        }
        let _e195 = diffuse;
        diffuse = abs(_e195);
        let _e197 = specFactor;
        specFactor = abs(_e197);
    } else {
        let _e199 = diffuse;
        diffuse = max(_e199, 0f);
        let _e201 = specFactor;
        specFactor = max(_e201, 0f);
    }
    let _e203 = specFactor;
    let _e207 = base;
    spec = ((vec4((pow(_e203, 10f) * 0.25f)) * _e207) * 0.8f);
    let _e210 = base;
    let _e211 = diffuse;
    let _e214 = spec;
    let _e216 = intens;
    out_color = (((_e210 * vec4(_e211)) + _e214) * vec4<f32>(_e216.x, _e216.y, _e216.z, 1f));
    let _e224 = unnamed.eyePos[3u];
    if (_e224 > 0.5f) {
        let _e226 = dbgCascade;
        if (_e226 == 0i) {
            local = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e228 = dbgCascade;
            if (_e228 == 1i) {
                local_1 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e230 = dbgCascade;
                local_1 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e230 == 2i)));
            }
            let _e234 = local_1;
            local = _e234;
        }
        let _e235 = local;
        tint = _e235;
        let _e236 = tint;
        let _e237 = out_color;
        let _e239 = (_e237.xyz * _e236);
        out_color[0u] = _e239.x;
        out_color[1u] = _e239.y;
        out_color[2u] = _e239.z;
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
