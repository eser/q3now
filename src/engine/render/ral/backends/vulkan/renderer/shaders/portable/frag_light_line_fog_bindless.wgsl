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
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> L_1: vec4<f32>;
var<private> V_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e127 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e127 + 0.5f));
    let _e132 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e134 = fogType;
    let _e137 = fogType;
    return (((_e132 > 0.5f) && (_e134 >= 1i)) && (_e137 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e127 = wired_advanced_fog_enabled_u0028_();
    if !(_e127) {
        return 0f;
    }
    let _e130 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e130, 0.000001f));
    let _e135 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e135 + 0.5f));
    let _e138 = fogType_1;
    if (_e138 == 1i) {
        let _e142 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e142 <= 0f) {
            return 0f;
        }
        let _e144 = viewDepth;
        let _e147 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e144 / _e147), 0f, 1f);
    }
    let _e152 = unnamed.advancedFogColorDensity[3u];
    let _e154 = viewDepth;
    opticalDepth = (max(_e152, 0f) * _e154);
    let _e156 = fogType_1;
    if (_e156 == 2i) {
        let _e158 = opticalDepth;
        return clamp((1f - exp(-(_e158))), 0f, 1f);
    }
    let _e163 = opticalDepth;
    let _e164 = opticalDepth;
    return clamp((1f - exp(-((_e163 * _e164)))), 0f, 1f);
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

    let _e147 = (*tag);
    bits = (u32(-(_e147)) - 1u);
    let _e151 = bits;
    inner = (f32((_e151 & 63u)) / 63f);
    let _e155 = bits;
    outer = (f32(((_e155 >> bitcast<u32>(6u)) & 63u)) / 63f);
    let _e161 = bits;
    fill = (f32(((_e161 >> bitcast<u32>(12u)) & 15u)) / 15f);
    let _e167 = bits;
    curve = ((_e167 >> bitcast<u32>(16u)) & 3u);
    let _e171 = bits;
    cookie = ((_e171 >> bitcast<u32>(18u)) & 3u);
    let _e175 = bits;
    bounce = (f32(((_e175 >> bitcast<u32>(20u)) & 3u)) / 20f);
    let _e181 = (*toLight);
    let _e183 = (*axis);
    cosine = dot(-(_e181), _e183);
    let _e185 = outer;
    let _e186 = inner;
    let _e187 = cosine;
    cone = smoothstep(_e185, _e186, _e187);
    let _e189 = cookie;
    let _e191 = cone;
    if ((_e189 != 0u) && (_e191 > 0f)) {
        let _e195 = (*axis)[2u];
        up = select(vec3<f32>(0f, 1f, 0f), vec3<f32>(0f, 0f, 1f), vec3((abs(_e195) < 0.99f)));
        let _e200 = up;
        let _e201 = (*axis);
        right = normalize(cross(_e200, _e201));
        let _e204 = (*toLight);
        let _e205 = right;
        let _e207 = (*toLight);
        let _e208 = (*axis);
        let _e209 = right;
        let _e213 = cosine;
        uv = (vec2<f32>(dot(_e204, _e205), dot(_e207, cross(_e208, _e209))) / vec2(max(_e213, 0.05f)));
        let _e217 = cookie;
        if (_e217 == 1u) {
            let _e220 = uv[0u];
            let _e223 = uv[1u];
            local = min(abs(_e220), abs(_e223));
        } else {
            let _e226 = cookie;
            if (_e226 == 2u) {
                let _e228 = uv;
                let _e229 = uv;
                local_1 = abs((dot(_e228, _e229) - 0.24f));
            } else {
                let _e234 = uv[0u];
                local_1 = abs((abs(_e234) - 0.32f));
            }
            let _e238 = local_1;
            local = _e238;
        }
        let _e239 = local;
        pattern = _e239;
        let _e240 = pattern;
        let _e244 = cone;
        cone = (_e244 * (1f - (0.35f * smoothstep(0.03f, 0.32f, _e240))));
    }
    let _e246 = (*distance2_);
    edge = max((1f - _e246), 0f);
    let _e249 = curve;
    if (_e249 == 0u) {
        let _e251 = edge;
        local_2 = _e251;
    } else {
        let _e252 = curve;
        if (_e252 == 1u) {
            let _e254 = edge;
            let _e255 = edge;
            local_3 = (_e254 * _e255);
        } else {
            let _e257 = edge;
            let _e258 = edge;
            let _e260 = curve;
            let _e263 = (*distance2_);
            local_3 = ((_e257 * _e258) / (1f + (select(12f, 4f, (_e260 == 2u)) * _e263)));
        }
        let _e267 = local_3;
        local_2 = _e267;
    }
    let _e268 = local_2;
    radial = _e268;
    let _e269 = radial;
    let _e270 = fill;
    let _e271 = cone;
    let _e274 = bounce;
    let _e275 = edge;
    let _e277 = edge;
    return vec2<f32>((_e269 * mix(_e270, 1f, _e271)), ((_e274 * _e275) * _e277));
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e136 = unnamed.packed_indices[0i][0u];
    let _e142 = unnamed.packed_indices[0i][0u];
    let _e147 = textureDimensions(wired_bindless_images[(_e136 & 4095u)], 0i);
    ts = vec2<i32>(_e147);
    let _e150 = (*tc)[0u];
    let _e152 = ts[0u];
    let _e155 = dpdx((_e150 * f32(_e152)));
    dx = max(abs(_e155), 0.001f);
    let _e159 = (*tc)[1u];
    let _e161 = ts[1u];
    let _e164 = dpdy((_e159 * f32(_e161)));
    dy = max(abs(_e164), 0.001f);
    let _e167 = dx;
    let _e168 = dy;
    dxy = max(_e167, _e168);
    let _e170 = dxy;
    scale = max((1f / _e170), 1f);
    let _e173 = (*threshold);
    let _e174 = (*alpha);
    let _e175 = (*threshold);
    let _e177 = scale;
    ac = (_e173 + ((_e174 - _e175) * _e177));
    let _e180 = ac;
    return _e180;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e128 = (*c);
    (*c) = max(_e128, vec3<f32>(0f, 0f, 0f));
    let _e130 = (*c);
    cutoff = (_e130 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e132 = (*c);
    lo = (_e132 / vec3(12.92f));
    let _e135 = (*c);
    hi = pow(((_e135 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e140 = hi;
    let _e141 = lo;
    let _e142 = cutoff;
    return mix(_e140, _e141, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e142));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;

    let _e129 = (*role);
    let _e131 = (*role);
    let _e136 = unnamed.packed_indices[(_e129 / 4u)][(_e131 % 4u)];
    let _e139 = (*role);
    let _e141 = (*role);
    let _e146 = unnamed.packed_indices[(_e139 / 4u)][(_e141 % 4u)];
    let _e151 = (*uv_1);
    let _e152 = textureSample(wired_bindless_images[(_e136 & 4095u)], wired_bindless_samplers[((_e146 >> bitcast<u32>(12i)) & 255u)], _e151);
    c_1 = _e152;
    let _e153 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e153))) != 0i) {
        let _e158 = c_1;
        return _e158;
    }
    let _e159 = c_1;
    param = _e159.xyz;
    let _e161 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_1[0u] = _e161.x;
    c_1[1u] = _e161.y;
    c_1[2u] = _e161.z;
    let _e168 = c_1;
    return _e168;
}

fn wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b(eye: ptr<function, vec3<f32>>, ray: ptr<function, vec3<f32>>, lower: ptr<function, vec4<f32>>, upper: ptr<function, vec4<f32>>, extinction: ptr<function, f32>, lamp: ptr<function, vec4<f32>>, maskA: ptr<function, vec4<f32>>, maskB: ptr<function, vec4<f32>>) -> vec3<f32> {
    var lo_1: vec3<f32>;
    var hi_1: vec3<f32>;
    var inv: vec3<f32>;
    var a: vec3<f32>;
    var b: vec3<f32>;
    var nearT: vec3<f32>;
    var farT: vec3<f32>;
    var enter: f32;
    var leave: f32;
    var scale_1: vec4<f32>;
    var p: vec4<f32>;
    var q: vec4<f32>;
    var extent: vec3<f32>;
    var lightA: vec3<f32>;
    var lightB: vec3<f32>;
    var edge_1: f32;
    var distanceToSurface: f32;
    var direction: vec3<f32>;
    var strideT: f32;
    var stepStops: f32;
    var transmission: f32;
    var scatter: f32;
    var shaft: f32;
    var gridLo: vec3<f32>;
    var gridHi: vec3<f32>;
    var gridScale: vec3<f32>;
    var i: i32;
    var pos: vec3<f32>;
    var height: f32;
    var fold: f32;
    var strata: f32;
    var layer: f32;
    var density: f32;
    var nextT: f32;
    var da: vec3<f32>;
    var db: vec3<f32>;
    var fallA: f32;
    var fallB: f32;
    var direct: f32;
    var source: f32;
    var toLamp: vec3<f32>;
    var d2_: f32;
    var uv_2: vec3<f32>;
    var cell: vec3<f32>;
    var w: vec3<f32>;
    var x: i32;
    var a0_: f32;
    var local_4: f32;
    var a1_: f32;
    var local_5: f32;
    var packedBits: vec4<f32>;
    var bits_1: vec4<f32>;
    var shifted: vec4<f32>;
    var vis: vec4<f32>;
    var slices: vec2<f32>;
    var visibility: f32;
    var radial_1: f32;
    var mu: f32;
    var denom: f32;
    var phase: f32;
    var phi_855_: bool;

    let _e192 = (*lower);
    lo_1 = _e192.xyz;
    let _e194 = (*upper);
    hi_1 = _e194.xyz;
    let _e196 = (*ray);
    let _e199 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e196)) / max(abs(_e199), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e203 = lo_1;
    let _e204 = (*eye);
    let _e206 = inv;
    a = ((_e203 - _e204) * _e206);
    let _e208 = hi_1;
    let _e209 = (*eye);
    let _e211 = inv;
    b = ((_e208 - _e209) * _e211);
    let _e213 = a;
    let _e214 = b;
    nearT = min(_e213, _e214);
    let _e216 = a;
    let _e217 = b;
    farT = max(_e216, _e217);
    let _e220 = nearT[0u];
    let _e222 = nearT[1u];
    let _e224 = nearT[2u];
    enter = max(0f, max(_e220, max(_e222, _e224)));
    let _e229 = farT[0u];
    let _e231 = farT[1u];
    let _e233 = farT[2u];
    leave = min(1f, min(_e229, min(_e231, _e233)));
    let _e237 = leave;
    let _e238 = enter;
    if (_e237 <= _e238) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e241 = (*lower)[3u];
    let _e243 = scale_1;
    p = floor((vec4(_e241) / _e243));
    let _e247 = (*upper)[3u];
    let _e249 = scale_1;
    q = floor((vec4(_e247) / _e249));
    let _e252 = p;
    let _e253 = p;
    p = ((_e252 - (floor((_e253 / vec4(64f))) * 64f)) / vec4(63f));
    let _e261 = q;
    let _e262 = q;
    q = ((_e261 - (floor((_e262 / vec4(64f))) * 64f)) / vec4(63f));
    let _e270 = hi_1;
    let _e271 = lo_1;
    extent = ((_e270 - _e271) + vec3<f32>(0f, 0f, 128f));
    let _e274 = lo_1;
    let _e275 = p;
    let _e277 = extent;
    lightA = (_e274 + (_e275.xyz * _e277));
    let _e280 = lo_1;
    let _e281 = q;
    let _e283 = extent;
    lightB = (_e280 + (_e281.xyz * _e283));
    let _e287 = hi_1[2u];
    let _e289 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e287 - _e289) * 0.4f)));
    let _e294 = (*ray);
    distanceToSurface = max(length(_e294), 0.0001f);
    let _e297 = (*ray);
    let _e298 = distanceToSurface;
    direction = (_e297 / vec3(_e298));
    let _e301 = leave;
    let _e302 = enter;
    strideT = ((_e301 - _e302) * 0.25f);
    let _e305 = distanceToSurface;
    let _e306 = strideT;
    let _e308 = (*extinction);
    stepStops = ((_e305 * _e306) * _e308);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e310 = lo_1;
    let _e311 = (*lamp);
    let _e314 = (*lamp)[3u];
    gridLo = max(_e310, (_e311.xyz - vec3(_e314)));
    let _e318 = hi_1;
    let _e319 = (*lamp);
    let _e322 = (*lamp)[3u];
    gridHi = min(_e318, (_e319.xyz + vec3(_e322)));
    let _e326 = gridHi;
    let _e327 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e326 - _e327), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e331 = i;
        if (_e331 < 4i) {
            let _e333 = (*eye);
            let _e334 = (*ray);
            let _e335 = enter;
            let _e336 = i;
            let _e339 = strideT;
            pos = (_e333 + (_e334 * (_e335 + ((f32(_e336) + 0.5f) * _e339))));
            let _e345 = hi_1[2u];
            let _e347 = pos[2u];
            height = max((_e345 - _e347), 0f);
            let _e350 = pos;
            fold = sin(dot(_e350, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e353 = fold;
            let _e354 = pos;
            let _e356 = fold;
            strata = (_e353 * sin((dot(_e354, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e356)));
            let _e360 = height;
            let _e361 = strata;
            layer = max(0f, (_e360 * (1f + (0.32f * _e361))));
            let _e366 = edge_1;
            let _e367 = layer;
            let _e369 = height;
            let _e375 = strata;
            density = ((smoothstep(0f, _e366, _e367) * (0.78f + (0.42f * min((_e369 / 64f), 1f)))) * (1f + (0.22f * _e375)));
            let _e379 = transmission;
            let _e380 = stepStops;
            let _e382 = density;
            nextT = (_e379 * exp2((-(_e380) * _e382)));
            let _e386 = lightA;
            let _e387 = pos;
            da = (_e386 - _e387);
            let _e389 = lightB;
            let _e390 = pos;
            db = (_e389 - _e390);
            let _e392 = da;
            let _e393 = da;
            fallA = (16384f / (16384f + dot(_e392, _e393)));
            let _e397 = db;
            let _e398 = db;
            fallB = (16384f / (16384f + dot(_e397, _e398)));
            let _e403 = p[3u];
            let _e404 = fallA;
            let _e406 = direction;
            let _e407 = da;
            let _e410 = fallA;
            let _e417 = q[3u];
            let _e418 = fallB;
            let _e420 = direction;
            let _e421 = db;
            let _e424 = fallB;
            direct = (((_e403 * _e404) * (1f + (((0.65f * dot(_e406, _e407)) * sqrt(_e410)) / 128f))) + ((_e417 * _e418) * (1f + (((0.65f * dot(_e420, _e421)) * sqrt(_e424)) / 128f))));
            let _e432 = p[3u];
            let _e434 = q[3u];
            let _e438 = direct;
            source = ((1f - (0.12f * max(_e432, _e434))) + (1.1f * _e438));
            let _e441 = transmission;
            let _e442 = nextT;
            let _e444 = source;
            let _e446 = scatter;
            scatter = (_e446 + ((_e441 - _e442) * _e444));
            let _e448 = (*lamp);
            let _e450 = pos;
            toLamp = (_e448.xyz - _e450);
            let _e452 = toLamp;
            let _e453 = toLamp;
            d2_ = dot(_e452, _e453);
            let _e456 = (*lamp)[3u];
            let _e457 = (_e456 > 0f);
            phi_855_ = _e457;
            if _e457 {
                let _e458 = d2_;
                let _e460 = (*lamp)[3u];
                let _e462 = (*lamp)[3u];
                phi_855_ = (_e458 < (_e460 * _e462));
            }
            let _e466 = phi_855_;
            if _e466 {
                let _e467 = pos;
                let _e468 = gridLo;
                let _e470 = gridScale;
                uv_2 = clamp((((_e467 - _e468) * _e470) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e474 = uv_2;
                cell = min(floor(_e474), vec3<f32>(6f, 6f, 1f));
                let _e477 = uv_2;
                let _e478 = cell;
                w = (_e477 - _e478);
                let _e481 = cell[0u];
                x = i32(_e481);
                let _e483 = x;
                if (_e483 < 4i) {
                    let _e485 = x;
                    let _e488 = (*maskA)[(_e485 & 3i)];
                    local_4 = _e488;
                } else {
                    let _e489 = x;
                    let _e492 = (*maskB)[(_e489 & 3i)];
                    local_4 = _e492;
                }
                let _e493 = local_4;
                a0_ = _e493;
                let _e494 = x;
                if (_e494 < 3i) {
                    let _e496 = x;
                    let _e500 = (*maskA)[((_e496 + 1i) & 3i)];
                    local_5 = _e500;
                } else {
                    let _e501 = x;
                    let _e505 = (*maskB)[((_e501 + 1i) & 3i)];
                    local_5 = _e505;
                }
                let _e506 = local_5;
                a1_ = _e506;
                let _e507 = a0_;
                let _e508 = a1_;
                let _e509 = a0_;
                let _e510 = a1_;
                let _e513 = cell[1u];
                let _e516 = cell[2u];
                packedBits = ((vec4<f32>(_e507, _e508, _e509, _e510) * exp2((-(_e513) - (8f * _e516)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e522 = packedBits;
                bits_1 = floor(_e522);
                let _e524 = bits_1;
                shifted = floor((_e524 * 0.5f));
                let _e527 = bits_1;
                let _e528 = shifted;
                let _e531 = shifted;
                let _e532 = shifted;
                let _e538 = w[1u];
                vis = mix((_e527 - (_e528 * 2f)), (_e531 - (floor((_e532 * 0.5f)) * 2f)), vec4(_e538));
                let _e541 = vis;
                let _e543 = vis;
                let _e546 = w[0u];
                slices = mix(_e541.xz, _e543.yw, vec2(_e546));
                let _e550 = slices[0u];
                let _e552 = slices[1u];
                let _e554 = w[2u];
                visibility = mix(_e550, _e552, _e554);
                let _e556 = d2_;
                let _e558 = (*lamp)[3u];
                let _e560 = (*lamp)[3u];
                radial_1 = (1f - (_e556 / (_e558 * _e560)));
                let _e564 = direction;
                let _e565 = toLamp;
                let _e567 = d2_;
                mu = (dot(_e564, _e565) / sqrt((_e567 + 64f)));
                let _e571 = mu;
                denom = (1.2025f - (0.9f * _e571));
                let _e574 = denom;
                let _e575 = denom;
                phase = (0.7975f / (_e574 * sqrt(_e575)));
                let _e579 = transmission;
                let _e580 = nextT;
                let _e582 = visibility;
                let _e584 = radial_1;
                let _e586 = radial_1;
                let _e588 = phase;
                let _e590 = shaft;
                shaft = (_e590 + (((((_e579 - _e580) * _e582) * _e584) * _e586) * _e588));
            }
            let _e592 = nextT;
            transmission = _e592;
            continue;
        } else {
            break;
        }
        continuing {
            let _e593 = i;
            i = (_e593 + 1i);
        }
    }
    let _e595 = transmission;
    let _e596 = scatter;
    let _e597 = shaft;
    return vec3<f32>(_e595, _e596, _e597);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_1: vec3<f32>;
    var param_2: vec3<f32>;
    var param_3: vec4<f32>;
    var param_4: vec4<f32>;
    var param_5: f32;
    var param_6: vec4<f32>;
    var param_7: vec4<f32>;
    var param_8: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var param_11: i32;
    var param_12: f32;
    var param_13: f32;
    var param_14: vec2<f32>;
    var param_15: f32;
    var param_16: f32;
    var param_17: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var scale_2: f32;
    var local_6: f32;
    var LL: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var spill: f32;
    var weights: vec2<f32>;
    var param_18: f32;
    var param_19: vec3<f32>;
    var param_20: vec3<f32>;
    var param_21: f32;
    var intens: vec3<f32>;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;

    let _e167 = unnamed.fogEyeT[3u];
    if (_e167 > 0f) {
        let _e169 = fog_tex_coord_1;
        let _e171 = unnamed.fogEyeT;
        let _e175 = unnamed.fogEyeT;
        param_1 = _e175.xyz;
        param_2 = (_e169 - _e171.xyz);
        let _e178 = unnamed.fogDistanceVector;
        param_3 = _e178;
        let _e180 = unnamed.fogDepthVector;
        param_4 = _e180;
        let _e183 = unnamed.fogEyeT[3u];
        param_5 = _e183;
        param_6 = vec4<f32>(0f, 0f, 0f, 0f);
        param_7 = vec4<f32>(0f, 0f, 0f, 0f);
        param_8 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e184 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_1), (&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        transfer = _e184;
        let _e186 = transfer[0u];
        opacity = (1f - _e186);
        let _e189 = transfer[1u];
        let _e190 = opacity;
        let _e193 = vec3((_e189 / max(_e190, 0.000001f)));
        let _e194 = opacity;
        fog = vec4<f32>(_e193.x, _e193.y, _e193.z, _e194);
    } else {
        let _e202 = unnamed.packed_indices[0i][1u];
        let _e208 = unnamed.packed_indices[0i][1u];
        let _e213 = fog_tex_coord_1;
        let _e215 = textureSample(wired_bindless_images[(_e202 & 4095u)], wired_bindless_samplers[((_e208 >> bitcast<u32>(12i)) & 255u)], _e213.xy);
        fog = _e215;
    }
    let _e216 = frag_tex_coord_1;
    parallax_tc = _e216;
    let _e217 = N_1;
    Np = _e217;
    param_9 = 0u;
    let _e218 = parallax_tc;
    param_10 = _e218;
    param_11 = 0i;
    let _e219 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    base = _e219;
    if override_type_6_ {
        if override_type_6_1 {
            let _e221 = base[3u];
            base[3u] = select(0f, 1f, (_e221 > 0f));
        } else {
            if override_type_6_2 {
                let _e226 = base[3u];
                param_12 = alpha_test_value;
                param_13 = (1f - _e226);
                let _e228 = frag_tex_coord_1;
                param_14 = _e228;
                let _e229 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_12), (&param_13), (&param_14));
                base[3u] = _e229;
            } else {
                if override_type_6_3 {
                    param_15 = alpha_test_value;
                    let _e232 = base[3u];
                    param_16 = _e232;
                    let _e233 = frag_tex_coord_1;
                    param_17 = _e233;
                    let _e234 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_15), (&param_16), (&param_17));
                    base[3u] = _e234;
                }
            }
        }
    } else {
        if override_type_6_4 {
            let _e237 = base[3u];
            if (_e237 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e240 = base[3u];
                if (_e240 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_6_6 {
                    let _e243 = base[3u];
                    if (_e243 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e246 = unnamed.lightColor;
    lightColorRadius = _e246;
    let _e249 = unnamed.lightVector[3u];
    if (_e249 < 0f) {
        local_6 = 0f;
    } else {
        let _e251 = L_1;
        let _e255 = unnamed.lightVector;
        let _e260 = unnamed.lightVector[3u];
        local_6 = clamp((dot(-(_e251.xyz), _e255.xyz) * _e260), 0f, 1f);
    }
    let _e263 = local_6;
    scale_2 = _e263;
    let _e265 = unnamed.lightVector;
    let _e266 = scale_2;
    let _e268 = L_1;
    LL = ((_e265 * _e266) + _e268);
    let _e270 = LL;
    nL = normalize(_e270.xyz);
    let _e273 = V_1;
    nV = normalize(_e273.xyz);
    let _e276 = LL;
    let _e278 = LL;
    let _e282 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e276.xyz, _e278.xyz) * _e282));
    let _e285 = intensFactor;
    if (_e285 <= 0f) {
        discard;
    }
    spill = 0f;
    let _e289 = unnamed.lightVector[3u];
    if (_e289 < 0f) {
        let _e291 = intensFactor;
        let _e295 = unnamed.lightVector[3u];
        param_18 = _e295;
        let _e297 = unnamed.lightVector;
        param_19 = _e297.xyz;
        let _e299 = nL;
        param_20 = _e299;
        param_21 = (1f - _e291);
        let _e300 = wired_hybrid_light_u0028_f1_u003b_vf3_u003b_vf3_u003b_f1_u003b((&param_18), (&param_19), (&param_20), (&param_21));
        weights = _e300;
        let _e302 = weights[0u];
        intensFactor = _e302;
        let _e304 = weights[1u];
        spill = _e304;
    }
    let _e305 = lightColorRadius;
    let _e307 = intensFactor;
    intens = (_e305.xyz * _e307);
    let _e309 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e309;
    let _e310 = wired_advanced_fog_enabled_u0028_();
    if !(_e310) {
        let _e313 = fog[3u];
        fogAmount = _e313;
    }
    let _e314 = fogAmount;
    let _e316 = base;
    let _e318 = (_e316.xyz * (1f - _e314));
    base[0u] = _e318.x;
    base[1u] = _e318.y;
    base[2u] = _e318.z;
    let _e325 = Np;
    let _e326 = nL;
    diffuse = dot(_e325, _e326);
    let _e328 = Np;
    let _e329 = nL;
    let _e330 = nV;
    specFactor = dot(_e328, normalize((_e329 + _e330)));
    if override_type_6_7 {
        let _e334 = diffuse;
        let _e335 = Np;
        let _e336 = nV;
        if ((_e334 * dot(_e335, _e336)) <= 0f) {
            discard;
        }
        let _e340 = diffuse;
        diffuse = abs(_e340);
        let _e342 = specFactor;
        specFactor = abs(_e342);
    } else {
        let _e344 = diffuse;
        diffuse = max(_e344, 0f);
        let _e346 = specFactor;
        specFactor = max(_e346, 0f);
    }
    let _e348 = specFactor;
    let _e352 = base;
    spec = ((vec4((pow(_e348, 10f) * 0.25f)) * _e352) * 0.8f);
    let _e355 = base;
    let _e356 = diffuse;
    let _e359 = spec;
    let _e361 = intens;
    out_color = (((_e355 * vec4(_e356)) + _e359) * vec4<f32>(_e361.x, _e361.y, _e361.z, 1f));
    let _e367 = base;
    let _e369 = lightColorRadius;
    let _e372 = spill;
    let _e374 = out_color;
    let _e376 = (_e374.xyz + ((_e367.xyz * _e369.xyz) * _e372));
    out_color[0u] = _e376.x;
    out_color[1u] = _e376.y;
    out_color[2u] = _e376.z;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(2) L: vec4<f32>, @location(3) V: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    L_1 = L;
    V_1 = V;
    main_1();
    let _e13 = out_color;
    return _e13;
}
