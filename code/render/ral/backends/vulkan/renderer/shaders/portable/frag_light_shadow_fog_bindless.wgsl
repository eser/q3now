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

    let _e82 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e82 + 0.5f));
    let _e87 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e89 = fogType;
    let _e92 = fogType;
    return (((_e87 > 0.5f) && (_e89 >= 1i)) && (_e92 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e82 = wired_advanced_fog_enabled_u0028_();
    if !(_e82) {
        return 0f;
    }
    let _e85 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e85, 0.000001f));
    let _e90 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e90 + 0.5f));
    let _e93 = fogType_1;
    if (_e93 == 1i) {
        let _e97 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e97 <= 0f) {
            return 0f;
        }
        let _e99 = viewDepth;
        let _e102 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e99 / _e102), 0f, 1f);
    }
    let _e107 = unnamed.advancedFogColorDensity[3u];
    let _e109 = viewDepth;
    opticalDepth = (max(_e107, 0f) * _e109);
    let _e111 = fogType_1;
    if (_e111 == 2i) {
        let _e113 = opticalDepth;
        return clamp((1f - exp(-(_e113))), 0f, 1f);
    }
    let _e118 = opticalDepth;
    let _e119 = opticalDepth;
    return clamp((1f - exp(-((_e118 * _e119)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_77_: bool;

    let _e86 = (*receiver);
    let _e87 = (*bias);
    z = (_e86 - _e87);
    let _e89 = (*worldDepth);
    let _e90 = z;
    world = select(1f, 0.88f, (_e89 < _e90));
    let _e93 = (*modelDepth);
    let _e94 = z;
    let _e95 = (_e93 >= _e94);
    phi_77_ = _e95;
    if !(_e95) {
        let _e97 = (*worldDepth);
        let _e98 = (*modelDepth);
        let _e100 = (*worldDepth);
        let _e101 = z;
        phi_77_ = ((_e97 > _e98) && (_e100 < _e101));
    }
    let _e105 = phi_77_;
    if _e105 {
        let _e106 = world;
        return _e106;
    }
    let _e107 = (*receiver);
    let _e108 = (*modelDepth);
    gap = ((_e107 - _e108) * 8192f);
    let _e111 = world;
    let _e112 = gap;
    return (_e111 * (0.48f + (0.52f * smoothstep(80f, 112f, _e112))));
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
    var phi_154_: bool;
    var phi_161_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e91 = c;
        if (_e91 < 3i) {
            let _e93 = c;
            let _e96 = unnamed.cascadeMVP[_e93];
            let _e97 = (*worldPos);
            p = (_e96 * vec4<f32>(_e97.x, _e97.y, _e97.z, 1f)).xyz;
            let _e105 = p[0u];
            let _e108 = p[1u];
            let _e111 = (max(abs(_e105), abs(_e108)) >= 0.99f);
            phi_154_ = _e111;
            if !(_e111) {
                let _e114 = p[2u];
                phi_154_ = (_e114 <= 0f);
            }
            let _e117 = phi_154_;
            phi_161_ = _e117;
            if !(_e117) {
                let _e120 = p[2u];
                phi_161_ = (_e120 >= 1f);
            }
            let _e123 = phi_161_;
            if _e123 {
                continue;
            }
            let _e124 = c;
            (*outCascade) = _e124;
            let _e125 = p;
            let _e130 = vec2<i32>(((_e125.xy * 128f) + vec2(128f)));
            let _e131 = c;
            xy = vec3<i32>(_e130.x, _e130.y, _e131);
            let _e135 = xy;
            let _e141 = textureLoad(shadowMap, vec2<i32>(_e135.x, _e135.y), i32(_e135.z), 0i);
            world_1 = _e141.x;
            let _e143 = xy;
            let _e144 = (_e143 + vec3<i32>(256i, 0i, 0i));
            let _e150 = textureLoad(shadowMap, vec2<i32>(_e144.x, _e144.y), i32(_e144.z), 0i);
            model = _e150.x;
            let _e152 = c;
            let _e153 = c;
            let _e159 = world_1;
            param = _e159;
            let _e160 = model;
            param_1 = _e160;
            let _e162 = p[2u];
            param_2 = _e162;
            param_3 = ((1.5f + (f32((_e152 * _e153)) * 2f)) / 8192f);
            let _e163 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e163;
        } else {
            break;
        }
        continuing {
            let _e164 = c;
            c = (_e164 + 1i);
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

    let _e91 = unnamed.packed_indices[0i][0u];
    let _e97 = unnamed.packed_indices[0i][0u];
    let _e102 = textureDimensions(wired_bindless_images[(_e91 & 4095u)], 0i);
    ts = vec2<i32>(_e102);
    let _e105 = (*tc)[0u];
    let _e107 = ts[0u];
    let _e110 = dpdx((_e105 * f32(_e107)));
    dx = max(abs(_e110), 0.001f);
    let _e114 = (*tc)[1u];
    let _e116 = ts[1u];
    let _e119 = dpdy((_e114 * f32(_e116)));
    dy = max(abs(_e119), 0.001f);
    let _e122 = dx;
    let _e123 = dy;
    dxy = max(_e122, _e123);
    let _e125 = dxy;
    scale = max((1f / _e125), 1f);
    let _e128 = (*threshold);
    let _e129 = (*alpha);
    let _e130 = (*threshold);
    let _e132 = scale;
    ac = (_e128 + ((_e129 - _e130) * _e132));
    let _e135 = ac;
    return _e135;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e83 = (*c_1);
    (*c_1) = max(_e83, vec3<f32>(0f, 0f, 0f));
    let _e85 = (*c_1);
    cutoff = (_e85 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e87 = (*c_1);
    lo = (_e87 / vec3(12.92f));
    let _e90 = (*c_1);
    hi = pow(((_e90 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e95 = hi;
    let _e96 = lo;
    let _e97 = cutoff;
    return mix(_e95, _e96, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e97));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_4: vec3<f32>;

    let _e84 = (*role);
    let _e86 = (*role);
    let _e91 = unnamed.packed_indices[(_e84 / 4u)][(_e86 % 4u)];
    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e106 = (*uv);
    let _e107 = textureSample(wired_bindless_images[(_e91 & 4095u)], wired_bindless_samplers[((_e101 >> bitcast<u32>(12i)) & 255u)], _e106);
    c_2 = _e107;
    let _e108 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e108))) != 0i) {
        let _e113 = c_2;
        return _e113;
    }
    let _e114 = c_2;
    param_4 = _e114.xyz;
    let _e116 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    c_2[0u] = _e116.x;
    c_2[1u] = _e116.y;
    c_2[2u] = _e116.z;
    let _e123 = c_2;
    return _e123;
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

    let _e111 = unnamed.packed_indices[0i][1u];
    let _e117 = unnamed.packed_indices[0i][1u];
    let _e122 = fog_tex_coord_1;
    let _e123 = textureSample(wired_bindless_images[(_e111 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    fog = _e123;
    let _e124 = frag_tex_coord_1;
    parallax_tc = _e124;
    let _e125 = N_1;
    Np = _e125;
    param_5 = 0u;
    let _e126 = parallax_tc;
    param_6 = _e126;
    param_7 = 0i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    base = _e127;
    if override_type_8_ {
        if override_type_8_1 {
            let _e129 = base[3u];
            base[3u] = select(0f, 1f, (_e129 > 0f));
        } else {
            if override_type_8_2 {
                let _e134 = base[3u];
                param_8 = alpha_test_value;
                param_9 = (1f - _e134);
                let _e136 = frag_tex_coord_1;
                param_10 = _e136;
                let _e137 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_8), (&param_9), (&param_10));
                base[3u] = _e137;
            } else {
                if override_type_8_3 {
                    param_11 = alpha_test_value;
                    let _e140 = base[3u];
                    param_12 = _e140;
                    let _e141 = frag_tex_coord_1;
                    param_13 = _e141;
                    let _e142 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_11), (&param_12), (&param_13));
                    base[3u] = _e142;
                }
            }
        }
    } else {
        if override_type_8_4 {
            let _e145 = base[3u];
            if (_e145 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_5 {
                let _e148 = base[3u];
                if (_e148 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_6 {
                    let _e151 = base[3u];
                    if (_e151 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e154 = unnamed.lightColor;
    lightColorRadius = _e154;
    let _e155 = L_1;
    nL = normalize(_e155.xyz);
    let _e158 = V_1;
    nV = normalize(_e158.xyz);
    let _e161 = L_1;
    let _e163 = L_1;
    let _e167 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e161.xyz, _e163.xyz) * _e167));
    let _e170 = intensFactor;
    if (_e170 <= 0f) {
        discard;
    }
    let _e172 = lightColorRadius;
    let _e174 = intensFactor;
    intens = (_e172.xyz * _e174);
    dbgCascade = 0i;
    let _e176 = shadowData_1;
    param_14 = _e176.xyz;
    let _e179 = shadowData_1[3u];
    param_15 = _e179;
    let _e180 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    let _e181 = param_16;
    dbgCascade = _e181;
    let _e182 = intens;
    intens = (_e182 * _e180);
    let _e184 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e184;
    let _e185 = wired_advanced_fog_enabled_u0028_();
    if !(_e185) {
        let _e188 = fog[3u];
        fogAmount = _e188;
    }
    let _e189 = fogAmount;
    let _e191 = base;
    let _e193 = (_e191.xyz * (1f - _e189));
    base[0u] = _e193.x;
    base[1u] = _e193.y;
    base[2u] = _e193.z;
    let _e200 = Np;
    let _e201 = nL;
    diffuse = dot(_e200, _e201);
    let _e203 = Np;
    let _e204 = nL;
    let _e205 = nV;
    specFactor = dot(_e203, normalize((_e204 + _e205)));
    if override_type_8_7 {
        let _e209 = diffuse;
        let _e210 = Np;
        let _e211 = nV;
        if ((_e209 * dot(_e210, _e211)) <= 0f) {
            discard;
        }
        let _e215 = diffuse;
        diffuse = abs(_e215);
        let _e217 = specFactor;
        specFactor = abs(_e217);
    } else {
        let _e219 = diffuse;
        diffuse = max(_e219, 0f);
        let _e221 = specFactor;
        specFactor = max(_e221, 0f);
    }
    let _e223 = specFactor;
    let _e227 = base;
    spec = ((vec4((pow(_e223, 10f) * 0.25f)) * _e227) * 0.8f);
    let _e230 = base;
    let _e231 = diffuse;
    let _e234 = spec;
    let _e236 = intens;
    out_color = (((_e230 * vec4(_e231)) + _e234) * vec4<f32>(_e236.x, _e236.y, _e236.z, 1f));
    let _e244 = unnamed.eyePos[3u];
    if (_e244 > 0.5f) {
        let _e246 = dbgCascade;
        if (_e246 == 0i) {
            local = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e248 = dbgCascade;
            if (_e248 == 1i) {
                local_1 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e250 = dbgCascade;
                local_1 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e250 == 2i)));
            }
            let _e254 = local_1;
            local = _e254;
        }
        let _e255 = local;
        tint = _e255;
        let _e256 = tint;
        let _e257 = out_color;
        let _e259 = (_e257.xyz * _e256);
        out_color[0u] = _e259.x;
        out_color[1u] = _e259.y;
        out_color[2u] = _e259.z;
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
