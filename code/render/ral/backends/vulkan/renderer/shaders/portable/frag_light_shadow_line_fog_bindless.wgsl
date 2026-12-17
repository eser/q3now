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

    let _e98 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e98 + 0.5f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e105 = fogType;
    let _e108 = fogType;
    return (((_e103 > 0.5f) && (_e105 >= 1i)) && (_e108 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e98 = wired_advanced_fog_enabled_u0028_();
    if !(_e98) {
        return 0f;
    }
    let _e101 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e101, 0.000001f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e106 + 0.5f));
    let _e109 = fogType_1;
    if (_e109 == 1i) {
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e113 <= 0f) {
            return 0f;
        }
        let _e115 = viewDepth;
        let _e118 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e115 / _e118), 0f, 1f);
    }
    let _e123 = unnamed.advancedFogColorDensity[3u];
    let _e125 = viewDepth;
    opticalDepth = (max(_e123, 0f) * _e125);
    let _e127 = fogType_1;
    if (_e127 == 2i) {
        let _e129 = opticalDepth;
        return clamp((1f - exp(-(_e129))), 0f, 1f);
    }
    let _e134 = opticalDepth;
    let _e135 = opticalDepth;
    return clamp((1f - exp(-((_e134 * _e135)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_108_: bool;
    var phi_115_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e104 = c;
        if (_e104 < 3i) {
            let _e106 = c;
            let _e109 = unnamed.cascadeMVP[_e106];
            let _e110 = (*worldPos);
            p = (_e109 * vec4<f32>(_e110.x, _e110.y, _e110.z, 1f)).xyz;
            let _e118 = p[0u];
            let _e121 = p[1u];
            let _e124 = (max(abs(_e118), abs(_e121)) >= 0.99f);
            phi_108_ = _e124;
            if !(_e124) {
                let _e127 = p[2u];
                phi_108_ = (_e127 <= 0f);
            }
            let _e130 = phi_108_;
            phi_115_ = _e130;
            if !(_e130) {
                let _e133 = p[2u];
                phi_115_ = (_e133 >= 1f);
            }
            let _e136 = phi_115_;
            if _e136 {
                continue;
            }
            let _e137 = c;
            (*outCascade) = _e137;
            let _e138 = p;
            let _e143 = vec2<i32>(((_e138.xy * 128f) + vec2(128f)));
            let _e144 = c;
            xy = vec3<i32>(_e143.x, _e143.y, _e144);
            let _e149 = p[2u];
            let _e150 = c;
            let _e151 = c;
            z = (_e149 - ((1.5f + (f32((_e150 * _e151)) * 2f)) / 8192f));
            let _e158 = xy;
            let _e164 = textureLoad(shadowMap, vec2<i32>(_e158.x, _e158.y), i32(_e158.z), 0i);
            let _e166 = z;
            world = select(1f, 0.88f, (_e164.x < _e166));
            let _e169 = xy;
            let _e170 = (_e169 + vec3<i32>(256i, 0i, 0i));
            let _e176 = textureLoad(shadowMap, vec2<i32>(_e170.x, _e170.y), i32(_e170.z), 0i);
            let _e178 = z;
            model = select(1f, 0.48f, (_e176.x < _e178));
            let _e181 = world;
            let _e182 = model;
            return (_e181 * _e182);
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

    let _e118 = (*tag);
    bits = (u32(-(_e118)) - 1u);
    let _e122 = bits;
    inner = (f32((_e122 & 63u)) / 63f);
    let _e126 = bits;
    outer = (f32(((_e126 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e132 = bits;
    fill = (f32(((_e132 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e138 = bits;
    curve = ((_e138 >> bitcast<u32>(16u)) & 3u);
    let _e142 = bits;
    cookie = ((_e142 >> bitcast<u32>(18u)) & 3u);
    let _e146 = bits;
    bounce = (f32(((_e146 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e152 = (*toLight);
    let _e154 = (*axis);
    cosine = dot(-(_e152), _e154);
    let _e156 = outer;
    let _e157 = inner;
    let _e158 = cosine;
    cone = smoothstep(_e156, _e157, _e158);
    let _e160 = cookie;
    let _e162 = cone;
    if ((_e160 != 0u) && (_e162 > 0f)) {
        let _e166 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e166) < 0.99f)));
        let _e171 = up;
        let _e172 = (*axis);
        right = normalize(cross(_e171, _e172));
        let _e175 = (*toLight);
        let _e176 = right;
        let _e178 = (*toLight);
        let _e179 = (*axis);
        let _e180 = right;
        let _e184 = cosine;
        uv = (vec2<f32>(dot(_e175, _e176), dot(_e178, cross(_e179, _e180))) / vec2(max(_e184, 0.05f)));
        let _e188 = cookie;
        if (_e188 == 1u) {
            let _e191 = uv[0u];
            let _e194 = uv[1u];
            local = min(abs(_e191), abs(_e194));
        } else {
            let _e197 = cookie;
            if (_e197 == 2u) {
                let _e199 = uv;
                let _e200 = uv;
                local_1 = abs((dot(_e199, _e200) - 0.24f));
            } else {
                let _e205 = uv[0u];
                local_1 = abs((abs(_e205) - 0.32f));
            }
            let _e209 = local_1;
            local = _e209;
        }
        let _e210 = local;
        pattern = _e210;
        let _e211 = pattern;
        let _e215 = cone;
        cone = (_e215 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e211))));
    }
    let _e217 = (*distance2_);
    edge = max((1f - _e217), 0f);
    let _e220 = curve;
    if (_e220 == 0u) {
        let _e222 = edge;
        local_2 = _e222;
    } else {
        let _e223 = curve;
        if (_e223 == 1u) {
            let _e225 = edge;
            let _e226 = edge;
            local_3 = (_e225 * _e226);
        } else {
            let _e228 = edge;
            let _e229 = edge;
            let _e231 = curve;
            let _e234 = (*distance2_);
            local_3 = ((_e228 * _e229) / (1f + (select(12f, 4f, (_e231 == 2u)) * _e234)));
        }
        let _e238 = local_3;
        local_2 = _e238;
    }
    let _e239 = local_2;
    radial = _e239;
    let _e240 = radial;
    let _e241 = fill;
    let _e242 = cone;
    let _e245 = bounce;
    let _e246 = edge;
    let _e248 = edge;
    return vec2<f32>((_e240 * mix(_e241, 1f, _e242)), ((_e245 * _e246) * _e248));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e107 = unnamed.packed_indices[0i][0u];
    let _e113 = unnamed.packed_indices[0i][0u];
    let _e118 = textureDimensions(wired_bindless_images[(_e107 & 4095u)], 0i);
    ts = vec2<i32>(_e118);
    let _e121 = (*tc)[0u];
    let _e123 = ts[0u];
    let _e126 = dpdx((_e121 * f32(_e123)));
    dx = max(abs(_e126), 0.001f);
    let _e130 = (*tc)[1u];
    let _e132 = ts[1u];
    let _e135 = dpdy((_e130 * f32(_e132)));
    dy = max(abs(_e135), 0.001f);
    let _e138 = dx;
    let _e139 = dy;
    dxy = max(_e138, _e139);
    let _e141 = dxy;
    scale = max((1f / _e141), 1f);
    let _e144 = (*threshold);
    let _e145 = (*alpha);
    let _e146 = (*threshold);
    let _e148 = scale;
    ac = (_e144 + ((_e145 - _e146) * _e148));
    let _e151 = ac;
    return _e151;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e99 = (*c_1);
    (*c_1) = max(_e99, vec3<f32>(0f, 0f, 0f));
    let _e101 = (*c_1);
    cutoff = (_e101 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e103 = (*c_1);
    lo = (_e103 / vec3(12.92f));
    let _e106 = (*c_1);
    hi = pow(((_e106 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e111 = hi;
    let _e112 = lo;
    let _e113 = cutoff;
    return mix(_e111, _e112, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e113));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;

    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e122 = (*uv_1);
    let _e123 = textureSample(wired_bindless_images[(_e107 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    c_2 = _e123;
    let _e124 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e124))) != 0i) {
        let _e129 = c_2;
        return _e129;
    }
    let _e130 = c_2;
    param = _e130.xyz;
    let _e132 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_2[0u] = _e132.x;
    c_2[1u] = _e132.y;
    c_2[2u] = _e132.z;
    let _e139 = c_2;
    return _e139;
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
    var dbgCascade: i32;
    var param_14: vec3<f32>;
    var param_15: f32;
    var param_16: i32;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;
    var tint: vec3<f32>;
    var local_5: vec3<f32>;
    var local_6: vec3<f32>;

    let _e136 = unnamed.packed_indices[0i][1u];
    let _e142 = unnamed.packed_indices[0i][1u];
    let _e147 = fog_tex_coord_1;
    let _e148 = textureSample(wired_bindless_images[(_e136 & 4095u)], wired_bindless_samplers[((_e142 >> bitcast<u32>(12i)) & 255u)], _e147);
    fog = _e148;
    let _e149 = frag_tex_coord_1;
    parallax_tc = _e149;
    let _e150 = N_1;
    Np = _e150;
    param_1 = 0u;
    let _e151 = parallax_tc;
    param_2 = _e151;
    param_3 = 0i;
    let _e152 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_1), (&param_2), (&param_3));
    base = _e152;
    if override_type_8_ {
        if override_type_8_1 {
            let _e154 = base[3u];
            base[3u] = select(0f, 1f, (_e154 > 0f));
        } else {
            if override_type_8_2 {
                let _e159 = base[3u];
                param_4 = alpha_test_value;
                param_5 = (1f - _e159);
                let _e161 = frag_tex_coord_1;
                param_6 = _e161;
                let _e162 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_4), (&param_5), (&param_6));
                base[3u] = _e162;
            } else {
                if override_type_8_3 {
                    param_7 = alpha_test_value;
                    let _e165 = base[3u];
                    param_8 = _e165;
                    let _e166 = frag_tex_coord_1;
                    param_9 = _e166;
                    let _e167 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_7), (&param_8), (&param_9));
                    base[3u] = _e167;
                }
            }
        }
    } else {
        if override_type_8_4 {
            let _e170 = base[3u];
            if (_e170 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_5 {
                let _e173 = base[3u];
                if (_e173 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_6 {
                    let _e176 = base[3u];
                    if (_e176 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e179 = unnamed.lightColor;
    lightColorRadius = _e179;
    let _e182 = unnamed.lightVector[3u];
    if (_e182 < 0f) {
        local_4 = 0f;
    } else {
        let _e184 = L_1;
        let _e188 = unnamed.lightVector;
        let _e193 = unnamed.lightVector[3u];
        local_4 = clamp((dot(-(_e184.xyz), _e188.xyz) * _e193), 0f, 1f);
    }
    let _e196 = local_4;
    scale_1 = _e196;
    let _e198 = unnamed.lightVector;
    let _e199 = scale_1;
    let _e201 = L_1;
    LL = ((_e198 * _e199) + _e201);
    let _e203 = LL;
    nL = normalize(_e203.xyz);
    let _e206 = V_1;
    nV = normalize(_e206.xyz);
    let _e209 = LL;
    let _e211 = LL;
    let _e215 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e209.xyz, _e211.xyz) * _e215));
    let _e218 = intensFactor;
    if (_e218 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e222 = unnamed.lightVector[3u];
    if (_e222 < 0f) {
        let _e224 = intensFactor;
        let _e228 = unnamed.lightVector[3u];
        param_10 = _e228;
        let _e230 = unnamed.lightVector;
        param_11 = _e230.xyz;
        let _e232 = nL;
        param_12 = _e232;
        param_13 = (1f - _e224);
        let _e233 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_10), (&param_11), (&param_12), (&param_13));
        weights = _e233;
        let _e235 = weights[0u];
        intensFactor = _e235;
        let _e237 = weights[1u];
        spill = _e237;
    }
    let _e238 = lightColorRadius;
    let _e240 = intensFactor;
    intens = (_e238.xyz * _e240);
    dbgCascade = 0i;
    let _e242 = shadowData_1;
    param_14 = _e242.xyz;
    let _e245 = shadowData_1[3u];
    param_15 = _e245;
    let _e246 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    let _e247 = param_16;
    dbgCascade = _e247;
    let _e248 = intens;
    intens = (_e248 * _e246);
    let _e250 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e250;
    let _e251 = wired_advanced_fog_enabled_u0028_();
    if !(_e251) {
        let _e254 = fog[3u];
        fogAmount = _e254;
    }
    let _e255 = fogAmount;
    let _e257 = base;
    let _e259 = (_e257.xyz * (1f - _e255));
    base[0u] = _e259.x;
    base[1u] = _e259.y;
    base[2u] = _e259.z;
    let _e266 = Np;
    let _e267 = nL;
    diffuse = dot(_e266, _e267);
    let _e269 = Np;
    let _e270 = nL;
    let _e271 = nV;
    specFactor = dot(_e269, normalize((_e270 + _e271)));
    if override_type_8_7 {
        let _e275 = diffuse;
        let _e276 = Np;
        let _e277 = nV;
        if ((_e275 * dot(_e276, _e277)) <= 0f) {
            discard;
        }
        let _e281 = diffuse;
        diffuse = abs(_e281);
        let _e283 = specFactor;
        specFactor = abs(_e283);
    } else {
        let _e285 = diffuse;
        diffuse = max(_e285, 0f);
        let _e287 = specFactor;
        specFactor = max(_e287, 0f);
    }
    let _e289 = specFactor;
    let _e293 = base;
    spec = ((vec4((pow(_e289, 10f) * 0.25f)) * _e293) * 0.8f);
    let _e296 = base;
    let _e297 = diffuse;
    let _e300 = spec;
    let _e302 = intens;
    out_color = (((_e296 * vec4(_e297)) + _e300) * vec4<f32>(_e302.x, _e302.y, _e302.z, 1f));
    let _e308 = base;
    let _e310 = lightColorRadius;
    let _e313 = spill;
    let _e315 = out_color;
    let _e317 = (_e315.xyz + ((_e308.xyz * _e310.xyz) * _e313));
    out_color[0u] = _e317.x;
    out_color[1u] = _e317.y;
    out_color[2u] = _e317.z;
    let _e326 = unnamed.eyePos[3u];
    if (_e326 > 0.5f) {
        let _e328 = dbgCascade;
        if (_e328 == 0i) {
            local_5 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e330 = dbgCascade;
            if (_e330 == 1i) {
                local_6 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e332 = dbgCascade;
                local_6 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e332 == 2i)));
            }
            let _e336 = local_6;
            local_5 = _e336;
        }
        let _e337 = local_5;
        tint = _e337;
        let _e338 = tint;
        let _e339 = out_color;
        let _e341 = (_e339.xyz * _e338);
        out_color[0u] = _e341.x;
        out_color[1u] = _e341.y;
        out_color[2u] = _e341.z;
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
