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
    _pad_to_packed_indices: array<vec4<f32>, 26>,
    packed_indices: array<vec4<u32>, 3>,
    _pad_worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
}

@id(15) override normal_format: i32 = 0i;
override override_type_8_: bool = (normal_format == 0i);
override override_type_8_1: bool = (normal_format == 1i);
@id(4) override tex_domain: i32 = 0i;
@id(13) override parallax_steps: i32 = 8i;
@id(12) override parallax_scale: f32 = 0.03f;
@id(3) override alpha_to_coverage: i32 = 0i;
override override_type_8_2: bool = (alpha_to_coverage != 0i);
@id(0) override alpha_test_func: i32 = 0i;
override override_type_8_3: bool = (alpha_test_func == 1i);
override override_type_8_4: bool = (alpha_test_func == 2i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_8_5: bool = (alpha_test_func == 3i);
override override_type_8_6: bool = (alpha_test_func == 1i);
override override_type_8_7: bool = (alpha_test_func == 2i);
override override_type_8_8: bool = (alpha_test_func == 3i);
@id(5) override abs_light: i32 = 0i;
override override_type_8_9: bool = (abs_light != 0i);

@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_position_1: vec3<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> V_1: vec4<f32>;
var<private> L_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e88 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e88 + 0.5f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e95 = fogType;
    let _e98 = fogType;
    return (((_e93 > 0.5f) && (_e95 >= 1i)) && (_e98 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e88 = wired_advanced_fog_enabled_u0028_();
    if !(_e88) {
        return 0f;
    }
    let _e91 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e91, 0.000001f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e96 + 0.5f));
    let _e99 = fogType_1;
    if (_e99 == 1i) {
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e103 <= 0f) {
            return 0f;
        }
        let _e105 = viewDepth;
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e105 / _e108), 0f, 1f);
    }
    let _e113 = unnamed.advancedFogColorDensity[3u];
    let _e115 = viewDepth;
    opticalDepth = (max(_e113, 0f) * _e115);
    let _e117 = fogType_1;
    if (_e117 == 2i) {
        let _e119 = opticalDepth;
        return clamp((1f - exp(-(_e119))), 0f, 1f);
    }
    let _e124 = opticalDepth;
    let _e125 = opticalDepth;
    return clamp((1f - exp(-((_e124 * _e125)))), 0f, 1f);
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

    let _e108 = (*tag);
    bits = (u32(-(_e108)) - 1u);
    let _e112 = bits;
    inner = (f32((_e112 & 63u)) / 63f);
    let _e116 = bits;
    outer = (f32(((_e116 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e122 = bits;
    fill = (f32(((_e122 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e128 = bits;
    curve = ((_e128 >> bitcast<u32>(16u)) & 3u);
    let _e132 = bits;
    cookie = ((_e132 >> bitcast<u32>(18u)) & 3u);
    let _e136 = bits;
    bounce = (f32(((_e136 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e142 = (*toLight);
    let _e144 = (*axis);
    cosine = dot(-(_e142), _e144);
    let _e146 = outer;
    let _e147 = inner;
    let _e148 = cosine;
    cone = smoothstep(_e146, _e147, _e148);
    let _e150 = cookie;
    let _e152 = cone;
    if ((_e150 != 0u) && (_e152 > 0f)) {
        let _e156 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e156) < 0.99f)));
        let _e161 = up;
        let _e162 = (*axis);
        right = normalize(cross(_e161, _e162));
        let _e165 = (*toLight);
        let _e166 = right;
        let _e168 = (*toLight);
        let _e169 = (*axis);
        let _e170 = right;
        let _e174 = cosine;
        uv = (vec2<f32>(dot(_e165, _e166), dot(_e168, cross(_e169, _e170))) / vec2(max(_e174, 0.05f)));
        let _e178 = cookie;
        if (_e178 == 1u) {
            let _e181 = uv[0u];
            let _e184 = uv[1u];
            local = min(abs(_e181), abs(_e184));
        } else {
            let _e187 = cookie;
            if (_e187 == 2u) {
                let _e189 = uv;
                let _e190 = uv;
                local_1 = abs((dot(_e189, _e190) - 0.24f));
            } else {
                let _e195 = uv[0u];
                local_1 = abs((abs(_e195) - 0.32f));
            }
            let _e199 = local_1;
            local = _e199;
        }
        let _e200 = local;
        pattern = _e200;
        let _e201 = pattern;
        let _e205 = cone;
        cone = (_e205 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e201))));
    }
    let _e207 = (*distance2_);
    edge = max((1f - _e207), 0f);
    let _e210 = curve;
    if (_e210 == 0u) {
        let _e212 = edge;
        local_2 = _e212;
    } else {
        let _e213 = curve;
        if (_e213 == 1u) {
            let _e215 = edge;
            let _e216 = edge;
            local_3 = (_e215 * _e216);
        } else {
            let _e218 = edge;
            let _e219 = edge;
            let _e221 = curve;
            let _e224 = (*distance2_);
            local_3 = ((_e218 * _e219) / (1f + (select(12f, 4f, (_e221 == 2u)) * _e224)));
        }
        let _e228 = local_3;
        local_2 = _e228;
    }
    let _e229 = local_2;
    radial = _e229;
    let _e230 = radial;
    let _e231 = fill;
    let _e232 = cone;
    let _e235 = bounce;
    let _e236 = edge;
    let _e238 = edge;
    return vec2<f32>((_e230 * mix(_e231, 1f, _e232)), ((_e235 * _e236) * _e238));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e97 = unnamed.packed_indices[0i][0u];
    let _e103 = unnamed.packed_indices[0i][0u];
    let _e108 = textureDimensions(wired_bindless_images[(_e97 & 4095u)], 0i);
    ts = vec2<i32>(_e108);
    let _e111 = (*tc)[0u];
    let _e113 = ts[0u];
    let _e116 = dpdx((_e111 * f32(_e113)));
    dx = max(abs(_e116), 0.001f);
    let _e120 = (*tc)[1u];
    let _e122 = ts[1u];
    let _e125 = dpdy((_e120 * f32(_e122)));
    dy = max(abs(_e125), 0.001f);
    let _e128 = dx;
    let _e129 = dy;
    dxy = max(_e128, _e129);
    let _e131 = dxy;
    scale = max((1f / _e131), 1f);
    let _e134 = (*threshold);
    let _e135 = (*alpha);
    let _e136 = (*threshold);
    let _e138 = scale;
    ac = (_e134 + ((_e135 - _e136) * _e138));
    let _e141 = ac;
    return _e141;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e89 = (*c);
    (*c) = max(_e89, vec3<f32>(0f, 0f, 0f));
    let _e91 = (*c);
    cutoff = (_e91 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e93 = (*c);
    lo = (_e93 / vec3(12.92f));
    let _e96 = (*c);
    hi = pow(((_e96 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e101 = hi;
    let _e102 = lo;
    let _e103 = cutoff;
    return mix(_e101, _e102, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e103));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;

    let _e90 = (*role);
    let _e92 = (*role);
    let _e97 = unnamed.packed_indices[(_e90 / 4u)][(_e92 % 4u)];
    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e112 = (*uv_1);
    let _e113 = textureSample(wired_bindless_images[(_e97 & 4095u)], wired_bindless_samplers[((_e107 >> bitcast<u32>(12i)) & 255u)], _e112);
    c_1 = _e113;
    let _e114 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e114))) != 0i) {
        let _e119 = c_1;
        return _e119;
    }
    let _e120 = c_1;
    param = _e120.xyz;
    let _e122 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_1[0u] = _e122.x;
    c_1[1u] = _e122.y;
    c_1[2u] = _e122.z;
    let _e129 = c_1;
    return _e129;
}

fn wired_bl_sample_normal_u0028_u1_u003b_vf2_u003b(role_1: ptr<function, u32>, uv_2: ptr<function, vec2<f32>>) -> vec3<f32> {
    var xy: vec2<f32>;
    var local_4: vec2<f32>;

    if override_type_8_ {
        let _e89 = (*role_1);
        let _e91 = (*role_1);
        let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
        let _e99 = (*role_1);
        let _e101 = (*role_1);
        let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
        let _e111 = (*uv_2);
        let _e112 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e106 >> bitcast<u32>(12i)) & 255u)], _e111);
        return ((_e112.xyz * 2f) - vec3(1f));
    }
    if override_type_8_1 {
        let _e117 = (*role_1);
        let _e119 = (*role_1);
        let _e124 = unnamed.packed_indices[(_e117 / 4u)][(_e119 % 4u)];
        let _e127 = (*role_1);
        let _e129 = (*role_1);
        let _e134 = unnamed.packed_indices[(_e127 / 4u)][(_e129 % 4u)];
        let _e139 = (*uv_2);
        let _e140 = textureSample(wired_bindless_images[(_e124 & 4095u)], wired_bindless_samplers[((_e134 >> bitcast<u32>(12i)) & 255u)], _e139);
        local_4 = ((_e140.xy * 2f) - vec2(1f));
    } else {
        let _e145 = (*role_1);
        let _e147 = (*role_1);
        let _e152 = unnamed.packed_indices[(_e145 / 4u)][(_e147 % 4u)];
        let _e155 = (*role_1);
        let _e157 = (*role_1);
        let _e162 = unnamed.packed_indices[(_e155 / 4u)][(_e157 % 4u)];
        let _e167 = (*uv_2);
        let _e168 = textureSample(wired_bindless_images[(_e152 & 4095u)], wired_bindless_samplers[((_e162 >> bitcast<u32>(12i)) & 255u)], _e167);
        local_4 = _e168.xy;
    }
    let _e170 = local_4;
    xy = _e170;
    let _e171 = xy;
    let _e172 = xy;
    let _e173 = xy;
    return vec3<f32>(_e171.x, _e171.y, sqrt(max(0f, (1f - dot(_e172, _e173)))));
}

fn main_1() {
    var fog: vec4<f32>;
    var dp1_: vec3<f32>;
    var dp2_: vec3<f32>;
    var duv1_: vec2<f32>;
    var duv2_: vec2<f32>;
    var dp2perp: vec3<f32>;
    var dp1perp: vec3<f32>;
    var T: vec3<f32>;
    var B: vec3<f32>;
    var invmax: f32;
    var TBN: mat3x3<f32>;
    var viewTS: vec3<f32>;
    var layerDepth: f32;
    var currentDepth: f32;
    var deltaUV: vec2<f32>;
    var currentUV: vec2<f32>;
    var currentMapDepth: f32;
    var i: i32;
    var i_1: i32;
    var parallax_tc: vec2<f32>;
    var mapNormal: vec3<f32>;
    var param_1: u32;
    var param_2: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_3: u32;
    var param_4: vec2<f32>;
    var param_5: i32;
    var param_6: f32;
    var param_7: f32;
    var param_8: vec2<f32>;
    var param_9: f32;
    var param_10: f32;
    var param_11: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var scale_1: f32;
    var local_5: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_12: f32;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: f32;
    var intens: vec3<f32>;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;

    let _e140 = unnamed.packed_indices[0i][1u];
    let _e146 = unnamed.packed_indices[0i][1u];
    let _e151 = fog_tex_coord_1;
    let _e152 = textureSample(wired_bindless_images[(_e140 & 4095u)], wired_bindless_samplers[((_e146 >> bitcast<u32>(12i)) & 255u)], _e151);
    fog = _e152;
    let _e153 = frag_position_1;
    let _e154 = dpdx(_e153);
    dp1_ = _e154;
    let _e155 = frag_position_1;
    let _e156 = dpdy(_e155);
    dp2_ = _e156;
    let _e157 = frag_tex_coord_1;
    let _e158 = dpdx(_e157);
    duv1_ = _e158;
    let _e159 = frag_tex_coord_1;
    let _e160 = dpdy(_e159);
    duv2_ = _e160;
    let _e161 = dp2_;
    let _e162 = N_1;
    dp2perp = cross(_e161, _e162);
    let _e164 = N_1;
    let _e165 = dp1_;
    dp1perp = cross(_e164, _e165);
    let _e167 = dp2perp;
    let _e169 = duv1_[0u];
    let _e171 = dp1perp;
    let _e173 = duv2_[0u];
    T = ((_e167 * _e169) + (_e171 * _e173));
    let _e176 = dp2perp;
    let _e178 = duv1_[1u];
    let _e180 = dp1perp;
    let _e182 = duv2_[1u];
    B = ((_e176 * _e178) + (_e180 * _e182));
    let _e185 = T;
    let _e186 = T;
    let _e188 = B;
    let _e189 = B;
    invmax = inverseSqrt(max(dot(_e185, _e186), dot(_e188, _e189)));
    let _e193 = T;
    let _e194 = invmax;
    let _e195 = (_e193 * _e194);
    let _e196 = B;
    let _e197 = invmax;
    let _e198 = (_e196 * _e197);
    let _e199 = N_1;
    TBN = mat3x3<f32>(vec3<f32>(_e195.x, _e195.y, _e195.z), vec3<f32>(_e198.x, _e198.y, _e198.z), vec3<f32>(_e199.x, _e199.y, _e199.z));
    let _e213 = TBN;
    let _e215 = V_1;
    viewTS = normalize((transpose(_e213) * normalize(_e215.xyz)));
    layerDepth = (1f / f32(parallax_steps));
    currentDepth = 0f;
    let _e222 = viewTS;
    let _e226 = viewTS[2u];
    deltaUV = ((_e222.xy * parallax_scale) / vec2((_e226 + 0.42f)));
    let _e231 = deltaUV;
    deltaUV = (_e231 / vec2(f32(parallax_steps)));
    let _e234 = frag_tex_coord_1;
    currentUV = _e234;
    let _e238 = unnamed.packed_indices[1i][1u];
    let _e244 = unnamed.packed_indices[1i][1u];
    let _e249 = currentUV;
    let _e250 = textureSample(wired_bindless_images[(_e238 & 4095u)], wired_bindless_samplers[((_e244 >> bitcast<u32>(12i)) & 255u)], _e249);
    currentMapDepth = (1f - _e250.w);
    i = 0i;
    loop {
        let _e253 = i;
        let _e255 = currentDepth;
        let _e256 = currentMapDepth;
        if ((_e253 < parallax_steps) && (_e255 < _e256)) {
            let _e259 = deltaUV;
            let _e260 = currentUV;
            currentUV = (_e260 - _e259);
            let _e265 = unnamed.packed_indices[1i][1u];
            let _e271 = unnamed.packed_indices[1i][1u];
            let _e276 = currentUV;
            let _e277 = textureSample(wired_bindless_images[(_e265 & 4095u)], wired_bindless_samplers[((_e271 >> bitcast<u32>(12i)) & 255u)], _e276);
            currentMapDepth = (1f - _e277.w);
            let _e280 = layerDepth;
            let _e281 = currentDepth;
            currentDepth = (_e281 + _e280);
            continue;
        } else {
            break;
        }
        continuing {
            let _e283 = i;
            i = (_e283 + 1i);
        }
    }
    i_1 = 0i;
    loop {
        let _e285 = i_1;
        if (_e285 < 2i) {
            let _e287 = deltaUV;
            deltaUV = (_e287 * 0.5f);
            let _e289 = layerDepth;
            layerDepth = (_e289 * 0.5f);
            let _e291 = currentDepth;
            let _e292 = currentMapDepth;
            if (_e291 > _e292) {
                let _e294 = deltaUV;
                let _e295 = currentUV;
                currentUV = (_e295 + _e294);
                let _e297 = layerDepth;
                let _e298 = currentDepth;
                currentDepth = (_e298 - _e297);
            } else {
                let _e300 = deltaUV;
                let _e301 = currentUV;
                currentUV = (_e301 - _e300);
                let _e303 = layerDepth;
                let _e304 = currentDepth;
                currentDepth = (_e304 + _e303);
            }
            let _e309 = unnamed.packed_indices[1i][1u];
            let _e315 = unnamed.packed_indices[1i][1u];
            let _e320 = currentUV;
            let _e321 = textureSample(wired_bindless_images[(_e309 & 4095u)], wired_bindless_samplers[((_e315 >> bitcast<u32>(12i)) & 255u)], _e320);
            currentMapDepth = (1f - _e321.w);
            continue;
        } else {
            break;
        }
        continuing {
            let _e324 = i_1;
            i_1 = (_e324 + 1i);
        }
    }
    let _e326 = currentUV;
    parallax_tc = _e326;
    param_1 = 5u;
    let _e327 = parallax_tc;
    param_2 = _e327;
    let _e328 = wired_bl_sample_normal_u0028_u1_u003b_vf2_u003b((&param_1), (&param_2));
    mapNormal = _e328;
    let _e329 = TBN;
    let _e330 = mapNormal;
    Np = normalize((_e329 * _e330));
    param_3 = 0u;
    let _e333 = parallax_tc;
    param_4 = _e333;
    param_5 = 0i;
    let _e334 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    base = _e334;
    if override_type_8_2 {
        if override_type_8_3 {
            let _e336 = base[3u];
            base[3u] = select(0f, 1f, (_e336 > 0f));
        } else {
            if override_type_8_4 {
                let _e341 = base[3u];
                param_6 = alpha_test_value;
                param_7 = (1f - _e341);
                let _e343 = frag_tex_coord_1;
                param_8 = _e343;
                let _e344 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_6), (&param_7), (&param_8));
                base[3u] = _e344;
            } else {
                if override_type_8_5 {
                    param_9 = alpha_test_value;
                    let _e347 = base[3u];
                    param_10 = _e347;
                    let _e348 = frag_tex_coord_1;
                    param_11 = _e348;
                    let _e349 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_9), (&param_10), (&param_11));
                    base[3u] = _e349;
                }
            }
        }
    } else {
        if override_type_8_6 {
            let _e352 = base[3u];
            if (_e352 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_7 {
                let _e355 = base[3u];
                if (_e355 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_8 {
                    let _e358 = base[3u];
                    if (_e358 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e361 = unnamed.lightColor;
    lightColorRadius = _e361;
    let _e364 = unnamed.lightVector[3u];
    if (_e364 < 0f) {
        local_5 = 0f;
    } else {
        let _e366 = L_1;
        let _e370 = unnamed.lightVector;
        let _e375 = unnamed.lightVector[3u];
        local_5 = clamp((dot(-(_e366.xyz), _e370.xyz) * _e375), 0f, 1f);
    }
    let _e378 = local_5;
    scale_1 = _e378;
    let _e380 = unnamed.lightVector;
    let _e381 = scale_1;
    let _e383 = L_1;
    LL = ((_e380 * _e381) + _e383);
    let _e385 = LL;
    nL = normalize(_e385.xyz);
    let _e388 = V_1;
    nV = normalize(_e388.xyz);
    let _e391 = LL;
    let _e393 = LL;
    let _e397 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e391.xyz, _e393.xyz) * _e397));
    let _e400 = intensFactor;
    if (_e400 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e404 = unnamed.lightVector[3u];
    if (_e404 < 0f) {
        let _e406 = intensFactor;
        let _e410 = unnamed.lightVector[3u];
        param_12 = _e410;
        let _e412 = unnamed.lightVector;
        param_13 = _e412.xyz;
        let _e414 = nL;
        param_14 = _e414;
        param_15 = (1f - _e406);
        let _e415 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
        weights = _e415;
        let _e417 = weights[0u];
        intensFactor = _e417;
        let _e419 = weights[1u];
        spill = _e419;
    }
    let _e420 = lightColorRadius;
    let _e422 = intensFactor;
    intens = (_e420.xyz * _e422);
    let _e424 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e424;
    let _e425 = wired_advanced_fog_enabled_u0028_();
    if !(_e425) {
        let _e428 = fog[3u];
        fogAmount = _e428;
    }
    let _e429 = fogAmount;
    let _e431 = base;
    let _e433 = (_e431.xyz * (1f - _e429));
    base[0u] = _e433.x;
    base[1u] = _e433.y;
    base[2u] = _e433.z;
    let _e440 = Np;
    let _e441 = nL;
    diffuse = dot(_e440, _e441);
    let _e443 = Np;
    let _e444 = nL;
    let _e445 = nV;
    specFactor = dot(_e443, normalize((_e444 + _e445)));
    if override_type_8_9 {
        let _e449 = diffuse;
        let _e450 = Np;
        let _e451 = nV;
        if ((_e449 * dot(_e450, _e451)) <= 0f) {
            discard;
        }
        let _e455 = diffuse;
        diffuse = abs(_e455);
        let _e457 = specFactor;
        specFactor = abs(_e457);
    } else {
        let _e459 = diffuse;
        diffuse = max(_e459, 0f);
        let _e461 = specFactor;
        specFactor = max(_e461, 0f);
    }
    let _e463 = specFactor;
    let _e467 = base;
    spec = ((vec4((pow(_e463, 10f) * 0.25f)) * _e467) * 0.8f);
    let _e470 = base;
    let _e471 = diffuse;
    let _e474 = spec;
    let _e476 = intens;
    out_color = (((_e470 * vec4(_e471)) + _e474) * vec4<f32>(_e476.x, _e476.y, _e476.z, 1f));
    let _e482 = base;
    let _e484 = lightColorRadius;
    let _e487 = spill;
    let _e489 = out_color;
    let _e491 = (_e489.xyz + ((_e482.xyz * _e484.xyz) * _e487));
    out_color[0u] = _e491.x;
    out_color[1u] = _e491.y;
    out_color[2u] = _e491.z;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(5) frag_position: vec3<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(3) V: vec4<f32>, @location(2) L: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_position_1 = frag_position;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    V_1 = V;
    L_1 = L;
    main_1();
    let _e15 = out_color;
    return _e15;
}
