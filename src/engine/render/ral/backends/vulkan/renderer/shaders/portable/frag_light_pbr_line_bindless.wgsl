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

fn FresnelSchlick_u0028_f1_u003b_vf3_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;

    let _e81 = (*cosTheta);
    t = (1f - _e81);
    let _e83 = t;
    let _e84 = t;
    t2_ = (_e83 * _e84);
    let _e86 = (*F0_);
    let _e87 = (*F0_);
    let _e90 = t2_;
    let _e91 = t2_;
    let _e93 = t;
    return (_e86 + ((vec3(1f) - _e87) * ((_e90 * _e91) * _e93)));
}

fn GeometrySchlickGGX_u0028_f1_u003b_f1_u003b(NdotV: ptr<function, f32>, roughness: ptr<function, f32>) -> f32 {
    var r: f32;
    var k: f32;

    let _e81 = (*roughness);
    r = (_e81 + 1f);
    let _e83 = r;
    let _e84 = r;
    k = ((_e83 * _e84) / 8f);
    let _e87 = (*NdotV);
    let _e88 = (*NdotV);
    let _e89 = k;
    let _e92 = k;
    return (_e87 / ((_e88 * (1f - _e89)) + _e92));
}

fn GeometrySmith_u0028_f1_u003b_f1_u003b_f1_u003b(NdotV_1: ptr<function, f32>, NdotL: ptr<function, f32>, roughness_1: ptr<function, f32>) -> f32 {
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;

    let _e84 = (*NdotV_1);
    param = _e84;
    let _e85 = (*roughness_1);
    param_1 = _e85;
    let _e86 = GeometrySchlickGGX_u0028_f1_u003b_f1_u003b((&param), (&param_1));
    let _e87 = (*NdotL);
    param_2 = _e87;
    let _e88 = (*roughness_1);
    param_3 = _e88;
    let _e89 = GeometrySchlickGGX_u0028_f1_u003b_f1_u003b((&param_2), (&param_3));
    return (_e86 * _e89);
}

fn DistributionGGX_u0028_f1_u003b_f1_u003b(NdotH: ptr<function, f32>, roughness_2: ptr<function, f32>) -> f32 {
    var a: f32;
    var a2_: f32;
    var denom: f32;

    let _e82 = (*roughness_2);
    let _e83 = (*roughness_2);
    a = (_e82 * _e83);
    let _e85 = a;
    let _e86 = a;
    a2_ = (_e85 * _e86);
    let _e88 = (*NdotH);
    let _e89 = (*NdotH);
    let _e91 = a2_;
    denom = (((_e88 * _e89) * (_e91 - 1f)) + 1f);
    let _e95 = a2_;
    let _e96 = denom;
    let _e98 = denom;
    return (_e95 / ((3.1415927f * _e96) * _e98));
}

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

    let _e100 = (*tag);
    bits = (u32(-(_e100)) - 1u);
    let _e104 = bits;
    inner = (f32((_e104 & 63u)) / 63f);
    let _e108 = bits;
    outer = (f32(((_e108 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e114 = bits;
    fill = (f32(((_e114 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e120 = bits;
    curve = ((_e120 >> bitcast<u32>(16u)) & 3u);
    let _e124 = bits;
    cookie = ((_e124 >> bitcast<u32>(18u)) & 3u);
    let _e128 = bits;
    bounce = (f32(((_e128 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e134 = (*toLight);
    let _e136 = (*axis);
    cosine = dot(-(_e134), _e136);
    let _e138 = outer;
    let _e139 = inner;
    let _e140 = cosine;
    cone = smoothstep(_e138, _e139, _e140);
    let _e142 = cookie;
    let _e144 = cone;
    if ((_e142 != 0u) && (_e144 > 0f)) {
        let _e148 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e148) < 0.99f)));
        let _e153 = up;
        let _e154 = (*axis);
        right = normalize(cross(_e153, _e154));
        let _e157 = (*toLight);
        let _e158 = right;
        let _e160 = (*toLight);
        let _e161 = (*axis);
        let _e162 = right;
        let _e166 = cosine;
        uv = (vec2<f32>(dot(_e157, _e158), dot(_e160, cross(_e161, _e162))) / vec2(max(_e166, 0.05f)));
        let _e170 = cookie;
        if (_e170 == 1u) {
            let _e173 = uv[0u];
            let _e176 = uv[1u];
            local = min(abs(_e173), abs(_e176));
        } else {
            let _e179 = cookie;
            if (_e179 == 2u) {
                let _e181 = uv;
                let _e182 = uv;
                local_1 = abs((dot(_e181, _e182) - 0.24f));
            } else {
                let _e187 = uv[0u];
                local_1 = abs((abs(_e187) - 0.32f));
            }
            let _e191 = local_1;
            local = _e191;
        }
        let _e192 = local;
        pattern = _e192;
        let _e193 = pattern;
        let _e197 = cone;
        cone = (_e197 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e193))));
    }
    let _e199 = (*distance2_);
    edge = max((1f - _e199), 0f);
    let _e202 = curve;
    if (_e202 == 0u) {
        let _e204 = edge;
        local_2 = _e204;
    } else {
        let _e205 = curve;
        if (_e205 == 1u) {
            let _e207 = edge;
            let _e208 = edge;
            local_3 = (_e207 * _e208);
        } else {
            let _e210 = edge;
            let _e211 = edge;
            let _e213 = curve;
            let _e216 = (*distance2_);
            local_3 = ((_e210 * _e211) / (1f + (select(12f, 4f, (_e213 == 2u)) * _e216)));
        }
        let _e220 = local_3;
        local_2 = _e220;
    }
    let _e221 = local_2;
    radial = _e221;
    let _e222 = radial;
    let _e223 = fill;
    let _e224 = cone;
    let _e227 = bounce;
    let _e228 = edge;
    let _e230 = edge;
    return vec2<f32>((_e222 * mix(_e223, 1f, _e224)), ((_e227 * _e228) * _e230));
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

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e81 = (*c);
    (*c) = max(_e81, vec3<f32>(0f, 0f, 0f));
    let _e83 = (*c);
    cutoff = (_e83 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e85 = (*c);
    lo = (_e85 / vec3(12.92f));
    let _e88 = (*c);
    hi = pow(((_e88 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e93 = hi;
    let _e94 = lo;
    let _e95 = cutoff;
    return mix(_e93, _e94, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e95));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_4: vec3<f32>;

    let _e82 = (*role);
    let _e84 = (*role);
    let _e89 = unnamed.packed_indices[(_e82 / 4u)][(_e84 % 4u)];
    let _e92 = (*role);
    let _e94 = (*role);
    let _e99 = unnamed.packed_indices[(_e92 / 4u)][(_e94 % 4u)];
    let _e104 = (*uv_1);
    let _e105 = textureSample(wired_bindless_images[(_e89 & 4095u)], wired_bindless_samplers[((_e99 >> bitcast<u32>(12i)) & 255u)], _e104);
    c_1 = _e105;
    let _e106 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e106))) != 0i) {
        let _e111 = c_1;
        return _e111;
    }
    let _e112 = c_1;
    param_4 = _e112.xyz;
    let _e114 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    c_1[0u] = _e114.x;
    c_1[1u] = _e114.y;
    c_1[2u] = _e114.z;
    let _e121 = c_1;
    return _e121;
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
    var fogAmount: f32;
    var pbr: vec3<f32>;
    var ao: f32;
    var roughness_3: f32;
    var metalness: f32;
    var halfVec: vec3<f32>;
    var NdotL_1: f32;
    var NdotV_2: f32;
    var NdotH_1: f32;
    var HdotV: f32;
    var F0_1: vec3<f32>;
    var D: f32;
    var param_18: f32;
    var param_19: f32;
    var G: f32;
    var param_20: f32;
    var param_21: f32;
    var param_22: f32;
    var F: vec3<f32>;
    var param_23: f32;
    var param_24: vec3<f32>;
    var specular: vec3<f32>;
    var kD: vec3<f32>;
    var diffuseColor: vec3<f32>;

    let _e127 = frag_tex_coord_1;
    parallax_tc = _e127;
    let _e128 = N_1;
    Np = _e128;
    param_5 = 0u;
    let _e129 = parallax_tc;
    param_6 = _e129;
    param_7 = 0i;
    let _e130 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    base = _e130;
    if override_type_6_ {
        if override_type_6_1 {
            let _e132 = base[3u];
            base[3u] = select(0f, 1f, (_e132 > 0f));
        } else {
            if override_type_6_2 {
                let _e137 = base[3u];
                param_8 = alpha_test_value;
                param_9 = (1f - _e137);
                let _e139 = frag_tex_coord_1;
                param_10 = _e139;
                let _e140 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_8), (&param_9), (&param_10));
                base[3u] = _e140;
            } else {
                if override_type_6_3 {
                    param_11 = alpha_test_value;
                    let _e143 = base[3u];
                    param_12 = _e143;
                    let _e144 = frag_tex_coord_1;
                    param_13 = _e144;
                    let _e145 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_11), (&param_12), (&param_13));
                    base[3u] = _e145;
                }
            }
        }
    } else {
        if override_type_6_4 {
            let _e148 = base[3u];
            if (_e148 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e151 = base[3u];
                if (_e151 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_6_6 {
                    let _e154 = base[3u];
                    if (_e154 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e157 = unnamed.lightColor;
    lightColorRadius = _e157;
    let _e160 = unnamed.lightVector[3u];
    if (_e160 < 0f) {
        local_4 = 0f;
    } else {
        let _e162 = L_1;
        let _e166 = unnamed.lightVector;
        let _e171 = unnamed.lightVector[3u];
        local_4 = clamp((dot(-(_e162.xyz), _e166.xyz) * _e171), 0f, 1f);
    }
    let _e174 = local_4;
    scale_1 = _e174;
    let _e176 = unnamed.lightVector;
    let _e177 = scale_1;
    let _e179 = L_1;
    LL = ((_e176 * _e177) + _e179);
    let _e181 = LL;
    nL = normalize(_e181.xyz);
    let _e184 = V_1;
    nV = normalize(_e184.xyz);
    let _e187 = LL;
    let _e189 = LL;
    let _e193 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e187.xyz, _e189.xyz) * _e193));
    let _e196 = intensFactor;
    if (_e196 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e200 = unnamed.lightVector[3u];
    if (_e200 < 0f) {
        let _e202 = intensFactor;
        let _e206 = unnamed.lightVector[3u];
        param_14 = _e206;
        let _e208 = unnamed.lightVector;
        param_15 = _e208.xyz;
        let _e210 = nL;
        param_16 = _e210;
        param_17 = (1f - _e202);
        let _e211 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_14), (&param_15), (&param_16), (&param_17));
        weights = _e211;
        let _e213 = weights[0u];
        intensFactor = _e213;
        let _e215 = weights[1u];
        spill = _e215;
    }
    let _e216 = lightColorRadius;
    let _e218 = intensFactor;
    intens = (_e216.xyz * _e218);
    let _e220 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e220;
    let _e221 = fogAmount;
    let _e223 = base;
    let _e225 = (_e223.xyz * (1f - _e221));
    base[0u] = _e225.x;
    base[1u] = _e225.y;
    base[2u] = _e225.z;
    let _e235 = unnamed.packed_indices[0i][3u];
    let _e241 = unnamed.packed_indices[0i][3u];
    let _e246 = parallax_tc;
    let _e247 = textureSample(wired_bindless_images[(_e235 & 4095u)], wired_bindless_samplers[((_e241 >> bitcast<u32>(12i)) & 255u)], _e246);
    pbr = _e247.xyz;
    let _e250 = pbr[0u];
    ao = _e250;
    let _e252 = pbr[1u];
    roughness_3 = clamp(_e252, 0.04f, 1f);
    let _e255 = pbr[2u];
    metalness = _e255;
    let _e256 = nL;
    let _e257 = nV;
    halfVec = normalize((_e256 + _e257));
    let _e260 = Np;
    let _e261 = nL;
    NdotL_1 = max(dot(_e260, _e261), 0f);
    let _e264 = Np;
    let _e265 = nV;
    NdotV_2 = max(dot(_e264, _e265), 0.001f);
    let _e268 = Np;
    let _e269 = halfVec;
    NdotH_1 = max(dot(_e268, _e269), 0f);
    let _e272 = halfVec;
    let _e273 = nV;
    HdotV = max(dot(_e272, _e273), 0f);
    if override_type_6_7 {
        let _e276 = NdotL_1;
        let _e277 = NdotV_2;
        if ((_e276 * _e277) <= 0f) {
            discard;
        }
        let _e280 = NdotL_1;
        NdotL_1 = abs(_e280);
        let _e282 = NdotV_2;
        NdotV_2 = abs(_e282);
    }
    let _e284 = base;
    let _e286 = metalness;
    F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e284.xyz, vec3(_e286));
    let _e289 = NdotH_1;
    param_18 = _e289;
    let _e290 = roughness_3;
    param_19 = _e290;
    let _e291 = DistributionGGX_u0028_f1_u003b_f1_u003b((&param_18), (&param_19));
    D = _e291;
    let _e292 = NdotV_2;
    param_20 = _e292;
    let _e293 = NdotL_1;
    param_21 = _e293;
    let _e294 = roughness_3;
    param_22 = _e294;
    let _e295 = GeometrySmith_u0028_f1_u003b_f1_u003b_f1_u003b((&param_20), (&param_21), (&param_22));
    G = _e295;
    let _e296 = HdotV;
    param_23 = _e296;
    let _e297 = F0_1;
    param_24 = _e297;
    let _e298 = FresnelSchlick_u0028_f1_u003b_vf3_u003b((&param_23), (&param_24));
    F = _e298;
    let _e299 = D;
    let _e300 = G;
    let _e302 = F;
    let _e304 = NdotV_2;
    let _e306 = NdotL_1;
    specular = ((_e302 * (_e299 * _e300)) / vec3(max(((4f * _e304) * _e306), 0.001f)));
    let _e311 = F;
    let _e313 = metalness;
    kD = ((vec3<f32>(1f, 1f, 1f) - _e311) * (1f - _e313));
    let _e316 = kD;
    let _e317 = base;
    diffuseColor = ((_e316 * _e317.xyz) / vec3(3.1415927f));
    let _e322 = diffuseColor;
    let _e323 = specular;
    let _e325 = NdotL_1;
    let _e327 = intens;
    let _e328 = (((_e322 + _e323) * _e325) * _e327);
    let _e330 = base[3u];
    out_color = vec4<f32>(_e328.x, _e328.y, _e328.z, _e330);
    let _e335 = base;
    let _e337 = lightColorRadius;
    let _e340 = spill;
    let _e342 = out_color;
    let _e344 = (_e342.xyz + ((_e335.xyz * _e337.xyz) * _e340));
    out_color[0u] = _e344.x;
    out_color[1u] = _e344.y;
    out_color[2u] = _e344.z;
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
