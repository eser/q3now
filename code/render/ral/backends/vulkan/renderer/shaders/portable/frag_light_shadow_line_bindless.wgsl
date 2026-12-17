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

    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e99 + 0.5f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e106 = fogType;
    let _e109 = fogType;
    return (((_e104 > 0.5f) && (_e106 >= 1i)) && (_e109 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e99 = wired_advanced_fog_enabled_u0028_();
    if !(_e99) {
        return 0f;
    }
    let _e102 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e102, 0.000001f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e107 + 0.5f));
    let _e110 = fogType_1;
    if (_e110 == 1i) {
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e114 <= 0f) {
            return 0f;
        }
        let _e116 = viewDepth;
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e116 / _e119), 0f, 1f);
    }
    let _e124 = unnamed.advancedFogColorDensity[3u];
    let _e126 = viewDepth;
    opticalDepth = (max(_e124, 0f) * _e126);
    let _e128 = fogType_1;
    if (_e128 == 2i) {
        let _e130 = opticalDepth;
        return clamp((1f - exp(-(_e130))), 0f, 1f);
    }
    let _e135 = opticalDepth;
    let _e136 = opticalDepth;
    return clamp((1f - exp(-((_e135 * _e136)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_109_: bool;
    var phi_116_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e105 = c;
        if (_e105 < 3i) {
            let _e107 = c;
            let _e110 = unnamed.cascadeMVP[_e107];
            let _e111 = (*worldPos);
            p = (_e110 * vec4<f32>(_e111.x, _e111.y, _e111.z, 1f)).xyz;
            let _e119 = p[0u];
            let _e122 = p[1u];
            let _e125 = (max(abs(_e119), abs(_e122)) >= 0.99f);
            phi_109_ = _e125;
            if !(_e125) {
                let _e128 = p[2u];
                phi_109_ = (_e128 <= 0f);
            }
            let _e131 = phi_109_;
            phi_116_ = _e131;
            if !(_e131) {
                let _e134 = p[2u];
                phi_116_ = (_e134 >= 1f);
            }
            let _e137 = phi_116_;
            if _e137 {
                continue;
            }
            let _e138 = c;
            (*outCascade) = _e138;
            let _e139 = p;
            let _e144 = vec2<i32>(((_e139.xy * 128f) + vec2(128f)));
            let _e145 = c;
            xy = vec3<i32>(_e144.x, _e144.y, _e145);
            let _e150 = p[2u];
            let _e151 = c;
            let _e152 = c;
            z = (_e150 - ((1.5f + (f32((_e151 * _e152)) * 2f)) / 8192f));
            let _e159 = xy;
            let _e165 = textureLoad(shadowMap, vec2<i32>(_e159.x, _e159.y), i32(_e159.z), 0i);
            let _e167 = z;
            world = select(1f, 0.88f, (_e165.x < _e167));
            let _e170 = xy;
            let _e171 = (_e170 + vec3<i32>(256i, 0i, 0i));
            let _e177 = textureLoad(shadowMap, vec2<i32>(_e171.x, _e171.y), i32(_e171.z), 0i);
            let _e179 = z;
            model = select(1f, 0.48f, (_e177.x < _e179));
            let _e182 = world;
            let _e183 = model;
            return (_e182 * _e183);
        } else {
            break;
        }
        continuing {
            let _e185 = c;
            c = (_e185 + 1i);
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

    let _e119 = (*tag);
    bits = (u32(-(_e119)) - 1u);
    let _e123 = bits;
    inner = (f32((_e123 & 63u)) / 63f);
    let _e127 = bits;
    outer = (f32(((_e127 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e133 = bits;
    fill = (f32(((_e133 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e139 = bits;
    curve = ((_e139 >> bitcast<u32>(16u)) & 3u);
    let _e143 = bits;
    cookie = ((_e143 >> bitcast<u32>(18u)) & 3u);
    let _e147 = bits;
    bounce = (f32(((_e147 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e153 = (*toLight);
    let _e155 = (*axis);
    cosine = dot(-(_e153), _e155);
    let _e157 = outer;
    let _e158 = inner;
    let _e159 = cosine;
    cone = smoothstep(_e157, _e158, _e159);
    let _e161 = cookie;
    let _e163 = cone;
    if ((_e161 != 0u) && (_e163 > 0f)) {
        let _e167 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e167) < 0.99f)));
        let _e172 = up;
        let _e173 = (*axis);
        right = normalize(cross(_e172, _e173));
        let _e176 = (*toLight);
        let _e177 = right;
        let _e179 = (*toLight);
        let _e180 = (*axis);
        let _e181 = right;
        let _e185 = cosine;
        uv = (vec2<f32>(dot(_e176, _e177), dot(_e179, cross(_e180, _e181))) / vec2(max(_e185, 0.05f)));
        let _e189 = cookie;
        if (_e189 == 1u) {
            let _e192 = uv[0u];
            let _e195 = uv[1u];
            local = min(abs(_e192), abs(_e195));
        } else {
            let _e198 = cookie;
            if (_e198 == 2u) {
                let _e200 = uv;
                let _e201 = uv;
                local_1 = abs((dot(_e200, _e201) - 0.24f));
            } else {
                let _e206 = uv[0u];
                local_1 = abs((abs(_e206) - 0.32f));
            }
            let _e210 = local_1;
            local = _e210;
        }
        let _e211 = local;
        pattern = _e211;
        let _e212 = pattern;
        let _e216 = cone;
        cone = (_e216 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e212))));
    }
    let _e218 = (*distance2_);
    edge = max((1f - _e218), 0f);
    let _e221 = curve;
    if (_e221 == 0u) {
        let _e223 = edge;
        local_2 = _e223;
    } else {
        let _e224 = curve;
        if (_e224 == 1u) {
            let _e226 = edge;
            let _e227 = edge;
            local_3 = (_e226 * _e227);
        } else {
            let _e229 = edge;
            let _e230 = edge;
            let _e232 = curve;
            let _e235 = (*distance2_);
            local_3 = ((_e229 * _e230) / (1f + (select(12f, 4f, (_e232 == 2u)) * _e235)));
        }
        let _e239 = local_3;
        local_2 = _e239;
    }
    let _e240 = local_2;
    radial = _e240;
    let _e241 = radial;
    let _e242 = fill;
    let _e243 = cone;
    let _e246 = bounce;
    let _e247 = edge;
    let _e249 = edge;
    return vec2<f32>((_e241 * mix(_e242, 1f, _e243)), ((_e246 * _e247) * _e249));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e108 = unnamed.packed_indices[0i][0u];
    let _e114 = unnamed.packed_indices[0i][0u];
    let _e119 = textureDimensions(wired_bindless_images[(_e108 & 4095u)], 0i);
    ts = vec2<i32>(_e119);
    let _e122 = (*tc)[0u];
    let _e124 = ts[0u];
    let _e127 = dpdx((_e122 * f32(_e124)));
    dx = max(abs(_e127), 0.001f);
    let _e131 = (*tc)[1u];
    let _e133 = ts[1u];
    let _e136 = dpdy((_e131 * f32(_e133)));
    dy = max(abs(_e136), 0.001f);
    let _e139 = dx;
    let _e140 = dy;
    dxy = max(_e139, _e140);
    let _e142 = dxy;
    scale = max((1f / _e142), 1f);
    let _e145 = (*threshold);
    let _e146 = (*alpha);
    let _e147 = (*threshold);
    let _e149 = scale;
    ac = (_e145 + ((_e146 - _e147) * _e149));
    let _e152 = ac;
    return _e152;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e100 = (*c_1);
    (*c_1) = max(_e100, vec3<f32>(0f, 0f, 0f));
    let _e102 = (*c_1);
    cutoff = (_e102 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e104 = (*c_1);
    lo = (_e104 / vec3(12.92f));
    let _e107 = (*c_1);
    hi = pow(((_e107 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e112 = hi;
    let _e113 = lo;
    let _e114 = cutoff;
    return mix(_e112, _e113, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e114));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;

    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e123 = (*uv_1);
    let _e124 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], _e123);
    c_2 = _e124;
    let _e125 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e125))) != 0i) {
        let _e130 = c_2;
        return _e130;
    }
    let _e131 = c_2;
    param = _e131.xyz;
    let _e133 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_2[0u] = _e133.x;
    c_2[1u] = _e133.y;
    c_2[2u] = _e133.z;
    let _e140 = c_2;
    return _e140;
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

    let _e133 = frag_tex_coord_1;
    parallax_tc = _e133;
    let _e134 = N_1;
    Np = _e134;
    param_1 = 0u;
    let _e135 = parallax_tc;
    param_2 = _e135;
    param_3 = 0i;
    let _e136 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_1), (&param_2), (&param_3));
    base = _e136;
    if override_type_8_ {
        if override_type_8_1 {
            let _e138 = base[3u];
            base[3u] = select(0f, 1f, (_e138 > 0f));
        } else {
            if override_type_8_2 {
                let _e143 = base[3u];
                param_4 = alpha_test_value;
                param_5 = (1f - _e143);
                let _e145 = frag_tex_coord_1;
                param_6 = _e145;
                let _e146 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_4), (&param_5), (&param_6));
                base[3u] = _e146;
            } else {
                if override_type_8_3 {
                    param_7 = alpha_test_value;
                    let _e149 = base[3u];
                    param_8 = _e149;
                    let _e150 = frag_tex_coord_1;
                    param_9 = _e150;
                    let _e151 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_7), (&param_8), (&param_9));
                    base[3u] = _e151;
                }
            }
        }
    } else {
        if override_type_8_4 {
            let _e154 = base[3u];
            if (_e154 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_5 {
                let _e157 = base[3u];
                if (_e157 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_6 {
                    let _e160 = base[3u];
                    if (_e160 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e163 = unnamed.lightColor;
    lightColorRadius = _e163;
    let _e166 = unnamed.lightVector[3u];
    if (_e166 < 0f) {
        local_4 = 0f;
    } else {
        let _e168 = L_1;
        let _e172 = unnamed.lightVector;
        let _e177 = unnamed.lightVector[3u];
        local_4 = clamp((dot(-(_e168.xyz), _e172.xyz) * _e177), 0f, 1f);
    }
    let _e180 = local_4;
    scale_1 = _e180;
    let _e182 = unnamed.lightVector;
    let _e183 = scale_1;
    let _e185 = L_1;
    LL = ((_e182 * _e183) + _e185);
    let _e187 = LL;
    nL = normalize(_e187.xyz);
    let _e190 = V_1;
    nV = normalize(_e190.xyz);
    let _e193 = LL;
    let _e195 = LL;
    let _e199 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e193.xyz, _e195.xyz) * _e199));
    let _e202 = intensFactor;
    if (_e202 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e206 = unnamed.lightVector[3u];
    if (_e206 < 0f) {
        let _e208 = intensFactor;
        let _e212 = unnamed.lightVector[3u];
        param_10 = _e212;
        let _e214 = unnamed.lightVector;
        param_11 = _e214.xyz;
        let _e216 = nL;
        param_12 = _e216;
        param_13 = (1f - _e208);
        let _e217 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_10), (&param_11), (&param_12), (&param_13));
        weights = _e217;
        let _e219 = weights[0u];
        intensFactor = _e219;
        let _e221 = weights[1u];
        spill = _e221;
    }
    let _e222 = lightColorRadius;
    let _e224 = intensFactor;
    intens = (_e222.xyz * _e224);
    dbgCascade = 0i;
    let _e226 = shadowData_1;
    param_14 = _e226.xyz;
    let _e229 = shadowData_1[3u];
    param_15 = _e229;
    let _e230 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    let _e231 = param_16;
    dbgCascade = _e231;
    let _e232 = intens;
    intens = (_e232 * _e230);
    let _e234 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e234;
    let _e235 = fogAmount;
    let _e237 = base;
    let _e239 = (_e237.xyz * (1f - _e235));
    base[0u] = _e239.x;
    base[1u] = _e239.y;
    base[2u] = _e239.z;
    let _e246 = Np;
    let _e247 = nL;
    diffuse = dot(_e246, _e247);
    let _e249 = Np;
    let _e250 = nL;
    let _e251 = nV;
    specFactor = dot(_e249, normalize((_e250 + _e251)));
    if override_type_8_7 {
        let _e255 = diffuse;
        let _e256 = Np;
        let _e257 = nV;
        if ((_e255 * dot(_e256, _e257)) <= 0f) {
            discard;
        }
        let _e261 = diffuse;
        diffuse = abs(_e261);
        let _e263 = specFactor;
        specFactor = abs(_e263);
    } else {
        let _e265 = diffuse;
        diffuse = max(_e265, 0f);
        let _e267 = specFactor;
        specFactor = max(_e267, 0f);
    }
    let _e269 = specFactor;
    let _e273 = base;
    spec = ((vec4((pow(_e269, 10f) * 0.25f)) * _e273) * 0.8f);
    let _e276 = base;
    let _e277 = diffuse;
    let _e280 = spec;
    let _e282 = intens;
    out_color = (((_e276 * vec4(_e277)) + _e280) * vec4<f32>(_e282.x, _e282.y, _e282.z, 1f));
    let _e288 = base;
    let _e290 = lightColorRadius;
    let _e293 = spill;
    let _e295 = out_color;
    let _e297 = (_e295.xyz + ((_e288.xyz * _e290.xyz) * _e293));
    out_color[0u] = _e297.x;
    out_color[1u] = _e297.y;
    out_color[2u] = _e297.z;
    let _e306 = unnamed.eyePos[3u];
    if (_e306 > 0.5f) {
        let _e308 = dbgCascade;
        if (_e308 == 0i) {
            local_5 = vec3<f32>(1f, 0.3f, 0.3f);
        } else {
            let _e310 = dbgCascade;
            if (_e310 == 1i) {
                local_6 = vec3<f32>(0.3f, 1f, 0.3f);
            } else {
                let _e312 = dbgCascade;
                local_6 = select(vec3<f32>(1f, 1f, 0.3f), vec3<f32>(0.3f, 0.3f, 1f), vec3((_e312 == 2i)));
            }
            let _e316 = local_6;
            local_5 = _e316;
        }
        let _e317 = local_5;
        tint = _e317;
        let _e318 = tint;
        let _e319 = out_color;
        let _e321 = (_e319.xyz * _e318);
        out_color[0u] = _e321.x;
        out_color[1u] = _e321.y;
        out_color[2u] = _e321.z;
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
