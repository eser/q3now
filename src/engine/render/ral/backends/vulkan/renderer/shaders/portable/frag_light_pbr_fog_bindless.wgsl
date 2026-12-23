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

fn FresnelSchlick_u0028_f1_u003b_vf3_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;

    let _e112 = (*cosTheta);
    t = (1f - _e112);
    let _e114 = t;
    let _e115 = t;
    t2_ = (_e114 * _e115);
    let _e117 = (*F0_);
    let _e118 = (*F0_);
    let _e121 = t2_;
    let _e122 = t2_;
    let _e124 = t;
    return (_e117 + ((vec3(1f) - _e118) * ((_e121 * _e122) * _e124)));
}

fn GeometrySchlickGGX_u0028_f1_u003b_f1_u003b(NdotV: ptr<function, f32>, roughness: ptr<function, f32>) -> f32 {
    var r: f32;
    var k: f32;

    let _e112 = (*roughness);
    r = (_e112 + 1f);
    let _e114 = r;
    let _e115 = r;
    k = ((_e114 * _e115) / 8f);
    let _e118 = (*NdotV);
    let _e119 = (*NdotV);
    let _e120 = k;
    let _e123 = k;
    return (_e118 / ((_e119 * (1f - _e120)) + _e123));
}

fn GeometrySmith_u0028_f1_u003b_f1_u003b_f1_u003b(NdotV_1: ptr<function, f32>, NdotL: ptr<function, f32>, roughness_1: ptr<function, f32>) -> f32 {
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;

    let _e115 = (*NdotV_1);
    param = _e115;
    let _e116 = (*roughness_1);
    param_1 = _e116;
    let _e117 = GeometrySchlickGGX_u0028_f1_u003b_f1_u003b((&param), (&param_1));
    let _e118 = (*NdotL);
    param_2 = _e118;
    let _e119 = (*roughness_1);
    param_3 = _e119;
    let _e120 = GeometrySchlickGGX_u0028_f1_u003b_f1_u003b((&param_2), (&param_3));
    return (_e117 * _e120);
}

fn DistributionGGX_u0028_f1_u003b_f1_u003b(NdotH: ptr<function, f32>, roughness_2: ptr<function, f32>) -> f32 {
    var a: f32;
    var a2_: f32;
    var denom: f32;

    let _e113 = (*roughness_2);
    let _e114 = (*roughness_2);
    a = (_e113 * _e114);
    let _e116 = a;
    let _e117 = a;
    a2_ = (_e116 * _e117);
    let _e119 = (*NdotH);
    let _e120 = (*NdotH);
    let _e122 = a2_;
    denom = (((_e119 * _e120) * (_e122 - 1f)) + 1f);
    let _e126 = a2_;
    let _e127 = denom;
    let _e129 = denom;
    return (_e126 / ((3.1415927f * _e127) * _e129));
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e111 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e111 + 0.5f));
    let _e116 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e118 = fogType;
    let _e121 = fogType;
    return (((_e116 > 0.5f) && (_e118 >= 1i)) && (_e121 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e111 = wired_advanced_fog_enabled_u0028_();
    if !(_e111) {
        return 0f;
    }
    let _e114 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e114, 0.000001f));
    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e119 + 0.5f));
    let _e122 = fogType_1;
    if (_e122 == 1i) {
        let _e126 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e126 <= 0f) {
            return 0f;
        }
        let _e128 = viewDepth;
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e128 / _e131), 0f, 1f);
    }
    let _e136 = unnamed.advancedFogColorDensity[3u];
    let _e138 = viewDepth;
    opticalDepth = (max(_e136, 0f) * _e138);
    let _e140 = fogType_1;
    if (_e140 == 2i) {
        let _e142 = opticalDepth;
        return clamp((1f - exp(-(_e142))), 0f, 1f);
    }
    let _e147 = opticalDepth;
    let _e148 = opticalDepth;
    return clamp((1f - exp(-((_e147 * _e148)))), 0f, 1f);
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e120 = unnamed.packed_indices[0i][0u];
    let _e126 = unnamed.packed_indices[0i][0u];
    let _e131 = textureDimensions(wired_bindless_images[(_e120 & 4095u)], 0i);
    ts = vec2<i32>(_e131);
    let _e134 = (*tc)[0u];
    let _e136 = ts[0u];
    let _e139 = dpdx((_e134 * f32(_e136)));
    dx = max(abs(_e139), 0.001f);
    let _e143 = (*tc)[1u];
    let _e145 = ts[1u];
    let _e148 = dpdy((_e143 * f32(_e145)));
    dy = max(abs(_e148), 0.001f);
    let _e151 = dx;
    let _e152 = dy;
    dxy = max(_e151, _e152);
    let _e154 = dxy;
    scale = max((1f / _e154), 1f);
    let _e157 = (*threshold);
    let _e158 = (*alpha);
    let _e159 = (*threshold);
    let _e161 = scale;
    ac = (_e157 + ((_e158 - _e159) * _e161));
    let _e164 = ac;
    return _e164;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e112 = (*c);
    (*c) = max(_e112, vec3<f32>(0f, 0f, 0f));
    let _e114 = (*c);
    cutoff = (_e114 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e116 = (*c);
    lo = (_e116 / vec3(12.92f));
    let _e119 = (*c);
    hi = pow(((_e119 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e124 = hi;
    let _e125 = lo;
    let _e126 = cutoff;
    return mix(_e124, _e125, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e126));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_4: vec3<f32>;

    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e123 = (*role);
    let _e125 = (*role);
    let _e130 = unnamed.packed_indices[(_e123 / 4u)][(_e125 % 4u)];
    let _e135 = (*uv);
    let _e136 = textureSample(wired_bindless_images[(_e120 & 4095u)], wired_bindless_samplers[((_e130 >> bitcast<u32>(12i)) & 255u)], _e135);
    c_1 = _e136;
    let _e137 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e137))) != 0i) {
        let _e142 = c_1;
        return _e142;
    }
    let _e143 = c_1;
    param_4 = _e143.xyz;
    let _e145 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    c_1[0u] = _e145.x;
    c_1[1u] = _e145.y;
    c_1[2u] = _e145.z;
    let _e152 = c_1;
    return _e152;
}

fn wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b(eye: ptr<function, vec3<f32>>, ray: ptr<function, vec3<f32>>, lower: ptr<function, vec4<f32>>, upper: ptr<function, vec4<f32>>, extinction: ptr<function, f32>, lamp: ptr<function, vec4<f32>>, maskA: ptr<function, vec4<f32>>, maskB: ptr<function, vec4<f32>>) -> vec3<f32> {
    var lo_1: vec3<f32>;
    var hi_1: vec3<f32>;
    var inv: vec3<f32>;
    var a_1: vec3<f32>;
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
    var edge: f32;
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
    var uv_1: vec3<f32>;
    var cell: vec3<f32>;
    var w: vec3<f32>;
    var x: i32;
    var a0_: f32;
    var local: f32;
    var a1_: f32;
    var local_1: f32;
    var packedBits: vec4<f32>;
    var bits: vec4<f32>;
    var shifted: vec4<f32>;
    var vis: vec4<f32>;
    var slices: vec2<f32>;
    var visibility: f32;
    var radial: f32;
    var mu: f32;
    var denom_1: f32;
    var phase: f32;
    var phi_763_: bool;

    let _e176 = (*lower);
    lo_1 = _e176.xyz;
    let _e178 = (*upper);
    hi_1 = _e178.xyz;
    let _e180 = (*ray);
    let _e183 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e180)) / max(abs(_e183), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e187 = lo_1;
    let _e188 = (*eye);
    let _e190 = inv;
    a_1 = ((_e187 - _e188) * _e190);
    let _e192 = hi_1;
    let _e193 = (*eye);
    let _e195 = inv;
    b = ((_e192 - _e193) * _e195);
    let _e197 = a_1;
    let _e198 = b;
    nearT = min(_e197, _e198);
    let _e200 = a_1;
    let _e201 = b;
    farT = max(_e200, _e201);
    let _e204 = nearT[0u];
    let _e206 = nearT[1u];
    let _e208 = nearT[2u];
    enter = max(0f, max(_e204, max(_e206, _e208)));
    let _e213 = farT[0u];
    let _e215 = farT[1u];
    let _e217 = farT[2u];
    leave = min(1f, min(_e213, min(_e215, _e217)));
    let _e221 = leave;
    let _e222 = enter;
    if (_e221 <= _e222) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e225 = (*lower)[3u];
    let _e227 = scale_1;
    p = floor((vec4(_e225) / _e227));
    let _e231 = (*upper)[3u];
    let _e233 = scale_1;
    q = floor((vec4(_e231) / _e233));
    let _e236 = p;
    let _e237 = p;
    p = ((_e236 - (floor((_e237 / vec4(64f))) * 64f)) / vec4(63f));
    let _e245 = q;
    let _e246 = q;
    q = ((_e245 - (floor((_e246 / vec4(64f))) * 64f)) / vec4(63f));
    let _e254 = hi_1;
    let _e255 = lo_1;
    extent = ((_e254 - _e255) + vec3<f32>(0f, 0f, 128f));
    let _e258 = lo_1;
    let _e259 = p;
    let _e261 = extent;
    lightA = (_e258 + (_e259.xyz * _e261));
    let _e264 = lo_1;
    let _e265 = q;
    let _e267 = extent;
    lightB = (_e264 + (_e265.xyz * _e267));
    let _e271 = hi_1[2u];
    let _e273 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e271 - _e273) * 0.4f)));
    let _e278 = (*ray);
    distanceToSurface = max(length(_e278), 0.0001f);
    let _e281 = (*ray);
    let _e282 = distanceToSurface;
    direction = (_e281 / vec3(_e282));
    let _e285 = leave;
    let _e286 = enter;
    strideT = ((_e285 - _e286) * 0.25f);
    let _e289 = distanceToSurface;
    let _e290 = strideT;
    let _e292 = (*extinction);
    stepStops = ((_e289 * _e290) * _e292);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e294 = lo_1;
    let _e295 = (*lamp);
    let _e298 = (*lamp)[3u];
    gridLo = max(_e294, (_e295.xyz - vec3(_e298)));
    let _e302 = hi_1;
    let _e303 = (*lamp);
    let _e306 = (*lamp)[3u];
    gridHi = min(_e302, (_e303.xyz + vec3(_e306)));
    let _e310 = gridHi;
    let _e311 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e310 - _e311), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e315 = i;
        if (_e315 < 4i) {
            let _e317 = (*eye);
            let _e318 = (*ray);
            let _e319 = enter;
            let _e320 = i;
            let _e323 = strideT;
            pos = (_e317 + (_e318 * (_e319 + ((f32(_e320) + 0.5f) * _e323))));
            let _e329 = hi_1[2u];
            let _e331 = pos[2u];
            height = max((_e329 - _e331), 0f);
            let _e334 = pos;
            fold = sin(dot(_e334, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e337 = fold;
            let _e338 = pos;
            let _e340 = fold;
            strata = (_e337 * sin((dot(_e338, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e340)));
            let _e344 = height;
            let _e345 = strata;
            layer = max(0f, (_e344 * (1f + (0.32f * _e345))));
            let _e350 = edge;
            let _e351 = layer;
            let _e353 = height;
            let _e359 = strata;
            density = ((smoothstep(0f, _e350, _e351) * (0.78f + (0.42f * min((_e353 / 64f), 1f)))) * (1f + (0.22f * _e359)));
            let _e363 = transmission;
            let _e364 = stepStops;
            let _e366 = density;
            nextT = (_e363 * exp2((-(_e364) * _e366)));
            let _e370 = lightA;
            let _e371 = pos;
            da = (_e370 - _e371);
            let _e373 = lightB;
            let _e374 = pos;
            db = (_e373 - _e374);
            let _e376 = da;
            let _e377 = da;
            fallA = (16384f / (16384f + dot(_e376, _e377)));
            let _e381 = db;
            let _e382 = db;
            fallB = (16384f / (16384f + dot(_e381, _e382)));
            let _e387 = p[3u];
            let _e388 = fallA;
            let _e390 = direction;
            let _e391 = da;
            let _e394 = fallA;
            let _e401 = q[3u];
            let _e402 = fallB;
            let _e404 = direction;
            let _e405 = db;
            let _e408 = fallB;
            direct = (((_e387 * _e388) * (1f + (((0.65f * dot(_e390, _e391)) * sqrt(_e394)) / 128f))) + ((_e401 * _e402) * (1f + (((0.65f * dot(_e404, _e405)) * sqrt(_e408)) / 128f))));
            let _e416 = p[3u];
            let _e418 = q[3u];
            let _e422 = direct;
            source = ((1f - (0.12f * max(_e416, _e418))) + (1.1f * _e422));
            let _e425 = transmission;
            let _e426 = nextT;
            let _e428 = source;
            let _e430 = scatter;
            scatter = (_e430 + ((_e425 - _e426) * _e428));
            let _e432 = (*lamp);
            let _e434 = pos;
            toLamp = (_e432.xyz - _e434);
            let _e436 = toLamp;
            let _e437 = toLamp;
            d2_ = dot(_e436, _e437);
            let _e440 = (*lamp)[3u];
            let _e441 = (_e440 > 0f);
            phi_763_ = _e441;
            if _e441 {
                let _e442 = d2_;
                let _e444 = (*lamp)[3u];
                let _e446 = (*lamp)[3u];
                phi_763_ = (_e442 < (_e444 * _e446));
            }
            let _e450 = phi_763_;
            if _e450 {
                let _e451 = pos;
                let _e452 = gridLo;
                let _e454 = gridScale;
                uv_1 = clamp((((_e451 - _e452) * _e454) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e458 = uv_1;
                cell = min(floor(_e458), vec3<f32>(6f, 6f, 1f));
                let _e461 = uv_1;
                let _e462 = cell;
                w = (_e461 - _e462);
                let _e465 = cell[0u];
                x = i32(_e465);
                let _e467 = x;
                if (_e467 < 4i) {
                    let _e469 = x;
                    let _e472 = (*maskA)[(_e469 & 3i)];
                    local = _e472;
                } else {
                    let _e473 = x;
                    let _e476 = (*maskB)[(_e473 & 3i)];
                    local = _e476;
                }
                let _e477 = local;
                a0_ = _e477;
                let _e478 = x;
                if (_e478 < 3i) {
                    let _e480 = x;
                    let _e484 = (*maskA)[((_e480 + 1i) & 3i)];
                    local_1 = _e484;
                } else {
                    let _e485 = x;
                    let _e489 = (*maskB)[((_e485 + 1i) & 3i)];
                    local_1 = _e489;
                }
                let _e490 = local_1;
                a1_ = _e490;
                let _e491 = a0_;
                let _e492 = a1_;
                let _e493 = a0_;
                let _e494 = a1_;
                let _e497 = cell[1u];
                let _e500 = cell[2u];
                packedBits = ((vec4<f32>(_e491, _e492, _e493, _e494) * exp2((-(_e497) - (8f * _e500)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e506 = packedBits;
                bits = floor(_e506);
                let _e508 = bits;
                shifted = floor((_e508 * 0.5f));
                let _e511 = bits;
                let _e512 = shifted;
                let _e515 = shifted;
                let _e516 = shifted;
                let _e522 = w[1u];
                vis = mix((_e511 - (_e512 * 2f)), (_e515 - (floor((_e516 * 0.5f)) * 2f)), vec4(_e522));
                let _e525 = vis;
                let _e527 = vis;
                let _e530 = w[0u];
                slices = mix(_e525.xz, _e527.yw, vec2(_e530));
                let _e534 = slices[0u];
                let _e536 = slices[1u];
                let _e538 = w[2u];
                visibility = mix(_e534, _e536, _e538);
                let _e540 = d2_;
                let _e542 = (*lamp)[3u];
                let _e544 = (*lamp)[3u];
                radial = (1f - (_e540 / (_e542 * _e544)));
                let _e548 = direction;
                let _e549 = toLamp;
                let _e551 = d2_;
                mu = (dot(_e548, _e549) / sqrt((_e551 + 64f)));
                let _e555 = mu;
                denom_1 = (1.2025f - (0.9f * _e555));
                let _e558 = denom_1;
                let _e559 = denom_1;
                phase = (0.7975f / (_e558 * sqrt(_e559)));
                let _e563 = transmission;
                let _e564 = nextT;
                let _e566 = visibility;
                let _e568 = radial;
                let _e570 = radial;
                let _e572 = phase;
                let _e574 = shaft;
                shaft = (_e574 + (((((_e563 - _e564) * _e566) * _e568) * _e570) * _e572));
            }
            let _e576 = nextT;
            transmission = _e576;
            continue;
        } else {
            break;
        }
        continuing {
            let _e577 = i;
            i = (_e577 + 1i);
        }
    }
    let _e579 = transmission;
    let _e580 = scatter;
    let _e581 = shaft;
    return vec3<f32>(_e579, _e580, _e581);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;
    var param_7: vec4<f32>;
    var param_8: vec4<f32>;
    var param_9: f32;
    var param_10: vec4<f32>;
    var param_11: vec4<f32>;
    var param_12: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var param_16: f32;
    var param_17: f32;
    var param_18: vec2<f32>;
    var param_19: f32;
    var param_20: f32;
    var param_21: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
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
    var param_22: f32;
    var param_23: f32;
    var G: f32;
    var param_24: f32;
    var param_25: f32;
    var param_26: f32;
    var F: vec3<f32>;
    var param_27: f32;
    var param_28: vec3<f32>;
    var specular: vec3<f32>;
    var kD: vec3<f32>;
    var diffuseColor: vec3<f32>;

    let _e162 = unnamed.fogEyeT[3u];
    if (_e162 > 0f) {
        let _e164 = fog_tex_coord_1;
        let _e166 = unnamed.fogEyeT;
        let _e170 = unnamed.fogEyeT;
        param_5 = _e170.xyz;
        param_6 = (_e164 - _e166.xyz);
        let _e173 = unnamed.fogDistanceVector;
        param_7 = _e173;
        let _e175 = unnamed.fogDepthVector;
        param_8 = _e175;
        let _e178 = unnamed.fogEyeT[3u];
        param_9 = _e178;
        param_10 = vec4<f32>(0f, 0f, 0f, 0f);
        param_11 = vec4<f32>(0f, 0f, 0f, 0f);
        param_12 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e179 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_5), (&param_6), (&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12));
        transfer = _e179;
        let _e181 = transfer[0u];
        opacity = (1f - _e181);
        let _e184 = transfer[1u];
        let _e185 = opacity;
        let _e188 = vec3((_e184 / max(_e185, 0.000001f)));
        let _e189 = opacity;
        fog = vec4<f32>(_e188.x, _e188.y, _e188.z, _e189);
    } else {
        let _e197 = unnamed.packed_indices[0i][1u];
        let _e203 = unnamed.packed_indices[0i][1u];
        let _e208 = fog_tex_coord_1;
        let _e210 = textureSample(wired_bindless_images[(_e197 & 4095u)], wired_bindless_samplers[((_e203 >> bitcast<u32>(12i)) & 255u)], _e208.xy);
        fog = _e210;
    }
    let _e211 = frag_tex_coord_1;
    parallax_tc = _e211;
    let _e212 = N_1;
    Np = _e212;
    param_13 = 0u;
    let _e213 = parallax_tc;
    param_14 = _e213;
    param_15 = 0i;
    let _e214 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    base = _e214;
    if override_type_6_ {
        if override_type_6_1 {
            let _e216 = base[3u];
            base[3u] = select(0f, 1f, (_e216 > 0f));
        } else {
            if override_type_6_2 {
                let _e221 = base[3u];
                param_16 = alpha_test_value;
                param_17 = (1f - _e221);
                let _e223 = frag_tex_coord_1;
                param_18 = _e223;
                let _e224 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_16), (&param_17), (&param_18));
                base[3u] = _e224;
            } else {
                if override_type_6_3 {
                    param_19 = alpha_test_value;
                    let _e227 = base[3u];
                    param_20 = _e227;
                    let _e228 = frag_tex_coord_1;
                    param_21 = _e228;
                    let _e229 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_19), (&param_20), (&param_21));
                    base[3u] = _e229;
                }
            }
        }
    } else {
        if override_type_6_4 {
            let _e232 = base[3u];
            if (_e232 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e235 = base[3u];
                if (_e235 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_6_6 {
                    let _e238 = base[3u];
                    if (_e238 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e241 = unnamed.lightColor;
    lightColorRadius = _e241;
    let _e242 = L_1;
    nL = normalize(_e242.xyz);
    let _e245 = V_1;
    nV = normalize(_e245.xyz);
    let _e248 = L_1;
    let _e250 = L_1;
    let _e254 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e248.xyz, _e250.xyz) * _e254));
    let _e257 = intensFactor;
    if (_e257 <= 0f) {
        discard;
    }
    let _e259 = lightColorRadius;
    let _e261 = intensFactor;
    intens = (_e259.xyz * _e261);
    let _e263 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e263;
    let _e264 = wired_advanced_fog_enabled_u0028_();
    if !(_e264) {
        let _e267 = fog[3u];
        fogAmount = _e267;
    }
    let _e268 = fogAmount;
    let _e270 = base;
    let _e272 = (_e270.xyz * (1f - _e268));
    base[0u] = _e272.x;
    base[1u] = _e272.y;
    base[2u] = _e272.z;
    let _e282 = unnamed.packed_indices[0i][3u];
    let _e288 = unnamed.packed_indices[0i][3u];
    let _e293 = parallax_tc;
    let _e294 = textureSample(wired_bindless_images[(_e282 & 4095u)], wired_bindless_samplers[((_e288 >> bitcast<u32>(12i)) & 255u)], _e293);
    pbr = _e294.xyz;
    let _e297 = pbr[0u];
    ao = _e297;
    let _e299 = pbr[1u];
    roughness_3 = clamp(_e299, 0.04f, 1f);
    let _e302 = pbr[2u];
    metalness = _e302;
    let _e303 = nL;
    let _e304 = nV;
    halfVec = normalize((_e303 + _e304));
    let _e307 = Np;
    let _e308 = nL;
    NdotL_1 = max(dot(_e307, _e308), 0f);
    let _e311 = Np;
    let _e312 = nV;
    NdotV_2 = max(dot(_e311, _e312), 0.001f);
    let _e315 = Np;
    let _e316 = halfVec;
    NdotH_1 = max(dot(_e315, _e316), 0f);
    let _e319 = halfVec;
    let _e320 = nV;
    HdotV = max(dot(_e319, _e320), 0f);
    if override_type_6_7 {
        let _e323 = NdotL_1;
        let _e324 = NdotV_2;
        if ((_e323 * _e324) <= 0f) {
            discard;
        }
        let _e327 = NdotL_1;
        NdotL_1 = abs(_e327);
        let _e329 = NdotV_2;
        NdotV_2 = abs(_e329);
    }
    let _e331 = base;
    let _e333 = metalness;
    F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), _e331.xyz, vec3(_e333));
    let _e336 = NdotH_1;
    param_22 = _e336;
    let _e337 = roughness_3;
    param_23 = _e337;
    let _e338 = DistributionGGX_u0028_f1_u003b_f1_u003b((&param_22), (&param_23));
    D = _e338;
    let _e339 = NdotV_2;
    param_24 = _e339;
    let _e340 = NdotL_1;
    param_25 = _e340;
    let _e341 = roughness_3;
    param_26 = _e341;
    let _e342 = GeometrySmith_u0028_f1_u003b_f1_u003b_f1_u003b((&param_24), (&param_25), (&param_26));
    G = _e342;
    let _e343 = HdotV;
    param_27 = _e343;
    let _e344 = F0_1;
    param_28 = _e344;
    let _e345 = FresnelSchlick_u0028_f1_u003b_vf3_u003b((&param_27), (&param_28));
    F = _e345;
    let _e346 = D;
    let _e347 = G;
    let _e349 = F;
    let _e351 = NdotV_2;
    let _e353 = NdotL_1;
    specular = ((_e349 * (_e346 * _e347)) / vec3(max(((4f * _e351) * _e353), 0.001f)));
    let _e358 = F;
    let _e360 = metalness;
    kD = ((vec3<f32>(1f, 1f, 1f) - _e358) * (1f - _e360));
    let _e363 = kD;
    let _e364 = base;
    diffuseColor = ((_e363 * _e364.xyz) / vec3(3.1415927f));
    let _e369 = diffuseColor;
    let _e370 = specular;
    let _e372 = NdotL_1;
    let _e374 = intens;
    let _e375 = (((_e369 + _e370) * _e372) * _e374);
    let _e377 = base[3u];
    out_color = vec4<f32>(_e375.x, _e375.y, _e375.z, _e377);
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
