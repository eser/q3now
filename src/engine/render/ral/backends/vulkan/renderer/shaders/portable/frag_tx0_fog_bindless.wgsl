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
    _pad_to_fog_light: array<vec4<f32>, 18>,
    fogLamp: vec4<f32>,
    fogRgb: vec4<f32>,
    fogMaskA: vec4<f32>,
    fogMaskB: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 4>,
    packed_indices: array<vec4<u32>, 3>,
    worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
    emissionRadiance: vec4<f32>,
    materialBaseColor: vec4<f32>,
    materialFactors: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(0) override alpha_test_func: i32 = 0i;
override override_type_5_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_5_1: bool = (alpha_test_func == 2i);
override override_type_5_2: bool = (alpha_test_func == 3i);
override override_type_5_3: bool = (lightmap_slot != 0i);
override override_type_5_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_5_5: bool = (acff == 1i);
override override_type_5_6: bool = (acff == 2i);
override override_type_5_7: bool = (acff == 3i);
override override_type_5_8: bool = (acff == 1i);
override override_type_5_9: bool = (acff == 2i);
override override_type_5_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_11: bool = (discard_mode == 1i);
override override_type_5_12: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> modelPosition_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e148 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e148 + 0.5f));
    let _e153 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e155 = fogType;
    let _e158 = fogType;
    return (((_e153 > 0.5f) && (_e155 >= 1i)) && (_e158 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e148 = wired_advanced_fog_enabled_u0028_();
    if !(_e148) {
        return 0f;
    }
    let _e151 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e151, 0.000001f));
    let _e156 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e156 + 0.5f));
    let _e159 = fogType_1;
    if (_e159 == 1i) {
        let _e163 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e163 <= 0f) {
            return 0f;
        }
        let _e165 = viewDepth;
        let _e168 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e165 / _e168), 0f, 1f);
    }
    let _e173 = unnamed.advancedFogColorDensity[3u];
    let _e175 = viewDepth;
    opticalDepth = (max(_e173, 0f) * _e175);
    let _e177 = fogType_1;
    if (_e177 == 2i) {
        let _e179 = opticalDepth;
        return clamp((1f - exp(-(_e179))), 0f, 1f);
    }
    let _e184 = opticalDepth;
    let _e185 = opticalDepth;
    return clamp((1f - exp(-((_e184 * _e185)))), 0f, 1f);
}

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e158 = (*hist)[1u];
    let _e159 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e158 * _e159) - 1f))));
    let _e166 = (*hist)[0u];
    raw = clamp(_e166, 0f, 1f);
    let _e168 = raw;
    let _e169 = raw;
    let _e173 = confidence;
    v = mix(1f, (_e168 * (0.35f + (0.65f * _e169))), _e173);
    let _e175 = (*tint);
    c = clamp(_e175, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e177 = c;
    let _e180 = v;
    let _e182 = c;
    let _e186 = v;
    let _e188 = c;
    let _e192 = v;
    bounce = (((((((((_e177 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e180) - (_e182 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e186) + (_e188 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e192);
    let _e194 = (*baked);
    light = dot(_e194, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e196 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e196)));
    let _e200 = weight;
    let _e202 = v;
    let _e204 = v;
    gain = (1f - (((0.72f * _e200) * _e202) * (1f - _e204)));
    let _e208 = gain;
    let _e209 = bounce;
    let _e210 = v;
    let _e213 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e209, vec3(_e210), vec3<f32>(1f, 1f, 1f)), vec3(_e213)) * _e208);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e153 = (*position);
    let _e154 = (*anchor);
    delta = (_e153 - _e154.xyz);
    let _e157 = (*axis);
    let _e158 = (*normal);
    facing = max(dot(_e157, _e158), 0f);
    let _e161 = facing;
    let _e162 = delta;
    let _e163 = delta;
    let _e166 = (*anchor)[3u];
    w = (_e161 / (1f + (dot(_e162, _e163) * _e166)));
    let _e170 = (*irradiance);
    let _e175 = w;
    let _e176 = w;
    return (vec4<f32>(_e170.x, _e170.y, _e170.z, 1f) * (_e175 * _e176));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e148 = (*rgb);
    let _e151 = unnamed.worldLightParams[0u];
    boosted = (_e148 * _e151);
    let _e154 = boosted[0u];
    let _e156 = boosted[1u];
    let _e158 = boosted[2u];
    peak = max(_e154, max(_e156, _e158));
    let _e161 = peak;
    if (_e161 > 1f) {
        let _e163 = peak;
        let _e164 = boosted;
        boosted = (_e164 / vec3(_e163));
    }
    let _e167 = boosted;
    return _e167;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e149 = (*c_1);
    (*c_1) = max(_e149, vec3<f32>(0f, 0f, 0f));
    let _e151 = (*c_1);
    cutoff = (_e151 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e153 = (*c_1);
    lo = (_e153 / vec3(12.92f));
    let _e156 = (*c_1);
    hi = pow(((_e156 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e161 = hi;
    let _e162 = lo;
    let _e163 = cutoff;
    return mix(_e161, _e162, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e163));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e151 = (*role);
    let _e153 = (*role);
    let _e158 = unnamed.packed_indices[(_e151 / 4u)][(_e153 % 4u)];
    let _e161 = (*role);
    let _e163 = (*role);
    let _e168 = unnamed.packed_indices[(_e161 / 4u)][(_e163 % 4u)];
    let _e173 = (*uv);
    let _e174 = textureSample(wired_bindless_images[(_e158 & 4095u)], wired_bindless_samplers[((_e168 >> bitcast<u32>(12i)) & 255u)], _e173);
    c_2 = _e174;
    let _e175 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e175))) == 0i) {
        let _e180 = c_2;
        param = _e180.xyz;
        let _e182 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e182.x;
        c_2[1u] = _e182.y;
        c_2[2u] = _e182.z;
    }
    let _e189 = (*slot);
    if (lightmap_slot == (_e189 + 1i)) {
        let _e192 = c_2;
        param_1 = _e192.xyz;
        let _e194 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e194.x;
        c_2[1u] = _e194.y;
        c_2[2u] = _e194.z;
    }
    let _e201 = c_2;
    return _e201;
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
    var scale: vec4<f32>;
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
    var w_1: vec3<f32>;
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
    var denom: f32;
    var phase: f32;
    var phi_694_: bool;

    let _e213 = (*lower);
    lo_1 = _e213.xyz;
    let _e215 = (*upper);
    hi_1 = _e215.xyz;
    let _e217 = (*ray);
    let _e220 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e217)) / max(abs(_e220), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e224 = lo_1;
    let _e225 = (*eye);
    let _e227 = inv;
    a = ((_e224 - _e225) * _e227);
    let _e229 = hi_1;
    let _e230 = (*eye);
    let _e232 = inv;
    b = ((_e229 - _e230) * _e232);
    let _e234 = a;
    let _e235 = b;
    nearT = min(_e234, _e235);
    let _e237 = a;
    let _e238 = b;
    farT = max(_e237, _e238);
    let _e241 = nearT[0u];
    let _e243 = nearT[1u];
    let _e245 = nearT[2u];
    enter = max(0f, max(_e241, max(_e243, _e245)));
    let _e250 = farT[0u];
    let _e252 = farT[1u];
    let _e254 = farT[2u];
    leave = min(1f, min(_e250, min(_e252, _e254)));
    let _e258 = leave;
    let _e259 = enter;
    if (_e258 <= _e259) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e262 = (*lower)[3u];
    let _e264 = scale;
    p = floor((vec4(_e262) / _e264));
    let _e268 = (*upper)[3u];
    let _e270 = scale;
    q = floor((vec4(_e268) / _e270));
    let _e273 = p;
    let _e274 = p;
    p = ((_e273 - (floor((_e274 / vec4(64f))) * 64f)) / vec4(63f));
    let _e282 = q;
    let _e283 = q;
    q = ((_e282 - (floor((_e283 / vec4(64f))) * 64f)) / vec4(63f));
    let _e291 = hi_1;
    let _e292 = lo_1;
    extent = ((_e291 - _e292) + vec3<f32>(0f, 0f, 128f));
    let _e295 = lo_1;
    let _e296 = p;
    let _e298 = extent;
    lightA = (_e295 + (_e296.xyz * _e298));
    let _e301 = lo_1;
    let _e302 = q;
    let _e304 = extent;
    lightB = (_e301 + (_e302.xyz * _e304));
    let _e308 = hi_1[2u];
    let _e310 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e308 - _e310) * 0.4f)));
    let _e315 = (*ray);
    distanceToSurface = max(length(_e315), 0.0001f);
    let _e318 = (*ray);
    let _e319 = distanceToSurface;
    direction = (_e318 / vec3(_e319));
    let _e322 = leave;
    let _e323 = enter;
    strideT = ((_e322 - _e323) * 0.25f);
    let _e326 = distanceToSurface;
    let _e327 = strideT;
    let _e329 = (*extinction);
    stepStops = ((_e326 * _e327) * _e329);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e331 = lo_1;
    let _e332 = (*lamp);
    let _e335 = (*lamp)[3u];
    gridLo = max(_e331, (_e332.xyz - vec3(_e335)));
    let _e339 = hi_1;
    let _e340 = (*lamp);
    let _e343 = (*lamp)[3u];
    gridHi = min(_e339, (_e340.xyz + vec3(_e343)));
    let _e347 = gridHi;
    let _e348 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e347 - _e348), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e352 = i;
        if (_e352 < 4i) {
            let _e354 = (*eye);
            let _e355 = (*ray);
            let _e356 = enter;
            let _e357 = i;
            let _e360 = strideT;
            pos = (_e354 + (_e355 * (_e356 + ((f32(_e357) + 0.5f) * _e360))));
            let _e366 = hi_1[2u];
            let _e368 = pos[2u];
            height = max((_e366 - _e368), 0f);
            let _e371 = pos;
            fold = sin(dot(_e371, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e374 = fold;
            let _e375 = pos;
            let _e377 = fold;
            strata = (_e374 * sin((dot(_e375, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e377)));
            let _e381 = height;
            let _e382 = strata;
            layer = max(0f, (_e381 * (1f + (0.32f * _e382))));
            let _e387 = edge;
            let _e388 = layer;
            let _e390 = height;
            let _e396 = strata;
            density = ((smoothstep(0f, _e387, _e388) * (0.78f + (0.42f * min((_e390 / 64f), 1f)))) * (1f + (0.22f * _e396)));
            let _e400 = transmission;
            let _e401 = stepStops;
            let _e403 = density;
            nextT = (_e400 * exp2((-(_e401) * _e403)));
            let _e407 = lightA;
            let _e408 = pos;
            da = (_e407 - _e408);
            let _e410 = lightB;
            let _e411 = pos;
            db = (_e410 - _e411);
            let _e413 = da;
            let _e414 = da;
            fallA = (16384f / (16384f + dot(_e413, _e414)));
            let _e418 = db;
            let _e419 = db;
            fallB = (16384f / (16384f + dot(_e418, _e419)));
            let _e424 = p[3u];
            let _e425 = fallA;
            let _e427 = direction;
            let _e428 = da;
            let _e431 = fallA;
            let _e438 = q[3u];
            let _e439 = fallB;
            let _e441 = direction;
            let _e442 = db;
            let _e445 = fallB;
            direct = (((_e424 * _e425) * (1f + (((0.65f * dot(_e427, _e428)) * sqrt(_e431)) / 128f))) + ((_e438 * _e439) * (1f + (((0.65f * dot(_e441, _e442)) * sqrt(_e445)) / 128f))));
            let _e453 = p[3u];
            let _e455 = q[3u];
            let _e459 = direct;
            source = ((1f - (0.12f * max(_e453, _e455))) + (1.1f * _e459));
            let _e462 = transmission;
            let _e463 = nextT;
            let _e465 = source;
            let _e467 = scatter;
            scatter = (_e467 + ((_e462 - _e463) * _e465));
            let _e469 = (*lamp);
            let _e471 = pos;
            toLamp = (_e469.xyz - _e471);
            let _e473 = toLamp;
            let _e474 = toLamp;
            d2_ = dot(_e473, _e474);
            let _e477 = (*lamp)[3u];
            let _e478 = (_e477 > 0f);
            phi_694_ = _e478;
            if _e478 {
                let _e479 = d2_;
                let _e481 = (*lamp)[3u];
                let _e483 = (*lamp)[3u];
                phi_694_ = (_e479 < (_e481 * _e483));
            }
            let _e487 = phi_694_;
            if _e487 {
                let _e488 = pos;
                let _e489 = gridLo;
                let _e491 = gridScale;
                uv_1 = clamp((((_e488 - _e489) * _e491) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e495 = uv_1;
                cell = min(floor(_e495), vec3<f32>(6f, 6f, 1f));
                let _e498 = uv_1;
                let _e499 = cell;
                w_1 = (_e498 - _e499);
                let _e502 = cell[0u];
                x = i32(_e502);
                let _e504 = x;
                if (_e504 < 4i) {
                    let _e506 = x;
                    let _e509 = (*maskA)[(_e506 & 3i)];
                    local = _e509;
                } else {
                    let _e510 = x;
                    let _e513 = (*maskB)[(_e510 & 3i)];
                    local = _e513;
                }
                let _e514 = local;
                a0_ = _e514;
                let _e515 = x;
                if (_e515 < 3i) {
                    let _e517 = x;
                    let _e521 = (*maskA)[((_e517 + 1i) & 3i)];
                    local_1 = _e521;
                } else {
                    let _e522 = x;
                    let _e526 = (*maskB)[((_e522 + 1i) & 3i)];
                    local_1 = _e526;
                }
                let _e527 = local_1;
                a1_ = _e527;
                let _e528 = a0_;
                let _e529 = a1_;
                let _e530 = a0_;
                let _e531 = a1_;
                let _e534 = cell[1u];
                let _e537 = cell[2u];
                packedBits = ((vec4<f32>(_e528, _e529, _e530, _e531) * exp2((-(_e534) - (8f * _e537)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e543 = packedBits;
                bits = floor(_e543);
                let _e545 = bits;
                shifted = floor((_e545 * 0.5f));
                let _e548 = bits;
                let _e549 = shifted;
                let _e552 = shifted;
                let _e553 = shifted;
                let _e559 = w_1[1u];
                vis = mix((_e548 - (_e549 * 2f)), (_e552 - (floor((_e553 * 0.5f)) * 2f)), vec4(_e559));
                let _e562 = vis;
                let _e564 = vis;
                let _e567 = w_1[0u];
                slices = mix(_e562.xz, _e564.yw, vec2(_e567));
                let _e571 = slices[0u];
                let _e573 = slices[1u];
                let _e575 = w_1[2u];
                visibility = mix(_e571, _e573, _e575);
                let _e577 = d2_;
                let _e579 = (*lamp)[3u];
                let _e581 = (*lamp)[3u];
                radial = (1f - (_e577 / (_e579 * _e581)));
                let _e585 = direction;
                let _e586 = toLamp;
                let _e588 = d2_;
                mu = (dot(_e585, _e586) / sqrt((_e588 + 64f)));
                let _e592 = mu;
                denom = (1.2025f - (0.9f * _e592));
                let _e595 = denom;
                let _e596 = denom;
                phase = (0.7975f / (_e595 * sqrt(_e596)));
                let _e600 = transmission;
                let _e601 = nextT;
                let _e603 = visibility;
                let _e605 = radial;
                let _e607 = radial;
                let _e609 = phase;
                let _e611 = shaft;
                shaft = (_e611 + (((((_e600 - _e601) * _e603) * _e605) * _e607) * _e609));
            }
            let _e613 = nextT;
            transmission = _e613;
            continue;
        } else {
            break;
        }
        continuing {
            let _e614 = i;
            i = (_e614 + 1i);
        }
    }
    let _e616 = transmission;
    let _e617 = scatter;
    let _e618 = shaft;
    return vec3<f32>(_e616, _e617, _e618);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_2: vec3<f32>;
    var param_3: vec3<f32>;
    var param_4: vec4<f32>;
    var param_5: vec4<f32>;
    var param_6: f32;
    var param_7: vec4<f32>;
    var param_8: vec4<f32>;
    var param_9: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_10: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var color0_: vec4<f32>;
    var basis: mat3x3<f32>;
    var position_1: vec3<f32>;
    var n: vec3<f32>;
    var gi: vec4<f32>;
    var i_1: i32;
    var param_14: vec4<f32>;
    var param_15: vec3<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec3<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_19: vec3<f32>;
    var param_20: vec3<f32>;
    var param_21: vec2<f32>;
    var param_22: f32;
    var fogAmount: f32;
    var phi_1239_: bool;
    var phi_1313_: bool;

    let _e186 = unnamed.fogEyeT[3u];
    if (_e186 > 0f) {
        let _e188 = fog_tex_coord_1;
        let _e190 = unnamed.fogEyeT;
        let _e194 = unnamed.fogEyeT;
        param_2 = _e194.xyz;
        param_3 = (_e188 - _e190.xyz);
        let _e197 = unnamed.fogDistanceVector;
        param_4 = _e197;
        let _e199 = unnamed.fogDepthVector;
        param_5 = _e199;
        let _e202 = unnamed.fogEyeT[3u];
        param_6 = _e202;
        let _e204 = unnamed.fogLamp;
        param_7 = _e204;
        let _e206 = unnamed.fogMaskA;
        param_8 = _e206;
        let _e208 = unnamed.fogMaskB;
        param_9 = _e208;
        let _e209 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e209;
        let _e211 = transfer[0u];
        opacity = (1f - _e211);
        let _e214 = unnamed.fogColor;
        let _e217 = transfer[1u];
        let _e220 = unnamed.fogRgb;
        let _e223 = transfer[2u];
        let _e226 = opacity;
        let _e229 = (((_e214.xyz * _e217) + (_e220.xyz * _e223)) / vec3(max(_e226, 0.000001f)));
        let _e230 = opacity;
        let _e233 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e229.x, _e229.y, _e229.z, (_e230 * _e233));
    } else {
        let _e242 = unnamed.packed_indices[0i][3u];
        let _e248 = unnamed.packed_indices[0i][3u];
        let _e253 = fog_tex_coord_1;
        let _e255 = textureSample(wired_bindless_images[(_e242 & 4095u)], wired_bindless_samplers[((_e248 >> bitcast<u32>(12i)) & 255u)], _e253.xy);
        let _e257 = unnamed.fogColor;
        fog = (_e255 * _e257);
    }
    let _e259 = frag_color0In_1;
    param_10 = _e259.xyz;
    let _e261 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e263 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e261.x, _e261.y, _e261.z, _e263);
    param_11 = 0u;
    let _e268 = frag_tex_coord0_1;
    param_12 = _e268;
    param_13 = 0i;
    let _e269 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e269;
    let _e270 = sampledColor0_;
    let _e271 = frag_color0_;
    color0_ = (_e270 * _e271);
    let _e275 = unnamed.emissionRadiance[3u];
    if (_e275 == 1f) {
        let _e279 = unnamed._pad_to_fog_light[13i];
        let _e280 = _e279.xyz;
        let _e283 = unnamed._pad_to_fog_light[14i];
        let _e284 = _e283.xyz;
        let _e287 = unnamed._pad_to_fog_light[15i];
        let _e288 = _e287.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e280.x, _e280.y, _e280.z), vec3<f32>(_e284.x, _e284.y, _e284.z), vec3<f32>(_e288.x, _e288.y, _e288.z));
        let _e302 = basis;
        let _e303 = modelPosition_1;
        position_1 = (_e302 * _e303);
        let _e305 = position_1;
        let _e306 = dpdx(_e305);
        let _e307 = position_1;
        let _e308 = dpdy(_e307);
        n = cross(_e306, _e308);
        let _e310 = n;
        let _e311 = n;
        let _e315 = n;
        n = (_e315 * inverseSqrt(max(dot(_e310, _e311), 0.00000000000000000001f)));
        let _e317 = n;
        let _e320 = unnamed._pad_to_fog_light[16i];
        let _e322 = position_1;
        if (dot(_e317, (_e320.xyz - _e322)) < 0f) {
            let _e326 = n;
            n = -(_e326);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i_1 = 1i;
        loop {
            let _e328 = i_1;
            if (_e328 < 13i) {
                let _e330 = i_1;
                let _e334 = unnamed._pad_to_fog_light[_e330][3u];
                if (_e334 <= 0f) {
                    break;
                }
                let _e336 = i_1;
                let _e337 = i_1;
                let _e339 = i_1;
                let _e343 = unnamed._pad_to_fog_light[_e336];
                param_14 = _e343;
                let _e346 = unnamed._pad_to_fog_light[(_e337 + 1i)];
                param_15 = _e346.xyz;
                let _e350 = unnamed._pad_to_fog_light[(_e339 + 2i)];
                param_16 = _e350.xyz;
                let _e352 = position_1;
                param_17 = _e352;
                let _e353 = n;
                param_18 = _e353;
                let _e354 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_14), (&param_15), (&param_16), (&param_17), (&param_18));
                let _e355 = gi;
                gi = (_e355 + _e354);
                continue;
            } else {
                break;
            }
            continuing {
                let _e357 = i_1;
                i_1 = (_e357 + 3i);
            }
        }
        let _e359 = sampledColor0_;
        let _e361 = gi;
        let _e365 = gi[3u];
        let _e369 = color0_;
        let _e371 = (_e369.xyz + ((_e359.xyz * _e361.xyz) / vec3(max(1f, _e365))));
        color0_[0u] = _e371.x;
        color0_[1u] = _e371.y;
        color0_[2u] = _e371.z;
    }
    let _e378 = color0_;
    base = _e378;
    if override_type_5_ {
        let _e380 = color0_[3u];
        if (_e380 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_1 {
            let _e383 = color0_[3u];
            if (_e383 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_2 {
                let _e386 = color0_[3u];
                if (_e386 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e388 = color0_;
    base = _e388;
    phi_1239_ = override_type_5_3;
    if override_type_5_3 {
        let _e390 = unnamed.worldLightParams;
        phi_1239_ = any((_e390.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e395 = phi_1239_;
    if _e395 {
        let _e398 = unnamed.worldLightParams[1u];
        wetness = clamp(_e398, 0f, 1f);
        let _e402 = unnamed.worldLightParams[2u];
        frost = clamp(_e402, 0f, 1f);
        let _e404 = base;
        luminance = dot(_e404.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e407 = wetness;
        let _e409 = base;
        let _e411 = (_e409.xyz * mix(1f, 0.82f, _e407));
        base[0u] = _e411.x;
        base[1u] = _e411.y;
        base[2u] = _e411.z;
        let _e418 = base;
        let _e420 = luminance;
        let _e422 = luminance;
        let _e424 = luminance;
        let _e426 = frost;
        let _e429 = mix(_e418.xyz, vec3<f32>((_e420 * 0.88f), (_e422 * 0.94f), _e424), vec3((_e426 * 0.55f)));
        base[0u] = _e429.x;
        base[1u] = _e429.y;
        base[2u] = _e429.z;
    }
    let _e438 = unnamed.materialFactors[0u];
    if (_e438 >= 0f) {
        let _e441 = unnamed.materialBaseColor;
        let _e442 = base;
        base = (_e442 * _e441);
    }
    let _e447 = unnamed.packed_indices[2i][3u];
    let _e449 = ((_e447 != 0u) && override_type_5_4);
    phi_1313_ = _e449;
    if _e449 {
        let _e450 = textureDimensions(gtaoMap, 0i);
        phi_1313_ = (vec2<i32>(_e450).x > 8i);
    }
    let _e455 = phi_1313_;
    if _e455 {
        let _e456 = sampledColor0_;
        tint_1 = _e456.xyz;
        let _e458 = sampledColor0_;
        baked_1 = _e458.xyz;
        let _e460 = gl_FragCoord_1;
        let _e463 = textureLoad(gtaoMap, vec2<i32>(_e460.xy), 0i);
        let _e464 = tint_1;
        param_19 = _e464;
        let _e465 = baked_1;
        param_20 = _e465;
        param_21 = _e463.xy;
        let _e468 = gl_FragCoord_1[3u];
        param_22 = _e468;
        let _e469 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_19), (&param_20), (&param_21), (&param_22));
        let _e470 = base;
        let _e472 = (_e470.xyz * _e469);
        base[0u] = _e472.x;
        base[1u] = _e472.y;
        base[2u] = _e472.z;
    }
    let _e479 = color0_;
    let _e482 = unnamed.emissionRadiance;
    let _e485 = base;
    let _e487 = (_e485.xyz + (_e479.xyz * _e482.xyz));
    base[0u] = _e487.x;
    base[1u] = _e487.y;
    base[2u] = _e487.z;
    let _e494 = wired_advanced_fog_enabled_u0028_();
    if _e494 {
        let _e495 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e495;
        if override_type_5_5 {
            let _e496 = fogAmount;
            let _e498 = base;
            let _e500 = (_e498.xyz * (1f - _e496));
            base[0u] = _e500.x;
            base[1u] = _e500.y;
            base[2u] = _e500.z;
        } else {
            if override_type_5_6 {
                let _e507 = fogAmount;
                let _e509 = base;
                base = (_e509 * (1f - _e507));
            } else {
                if override_type_5_7 {
                    let _e511 = fogAmount;
                    let _e514 = base[3u];
                    base[3u] = (_e514 * (1f - _e511));
                } else {
                    let _e517 = base;
                    let _e520 = unnamed.advancedFogColorDensity;
                    let _e522 = fogAmount;
                    let _e524 = mix(_e517.xyz, _e520.xyz, vec3(_e522));
                    base[0u] = _e524.x;
                    base[1u] = _e524.y;
                    base[2u] = _e524.z;
                }
            }
        }
    } else {
        if override_type_5_8 {
            let _e531 = base;
            let _e534 = fog[3u];
            let _e536 = (_e531.xyz * (1f - _e534));
            base[0u] = _e536.x;
            base[1u] = _e536.y;
            base[2u] = _e536.z;
        } else {
            if override_type_5_9 {
                let _e543 = base;
                let _e545 = fog[3u];
                base = (_e543 * (1f - _e545));
            } else {
                if override_type_5_10 {
                    let _e549 = base[3u];
                    let _e551 = fog[3u];
                    base[3u] = (_e549 * (1f - _e551));
                } else {
                    let _e555 = base;
                    let _e556 = fog;
                    let _e558 = fog[3u];
                    base = mix(_e555, _e556, vec4(_e558));
                }
            }
        }
    }
    if override_type_5_11 {
        let _e562 = base[3u];
        if (_e562 == 0f) {
            discard;
        }
    } else {
        if override_type_5_12 {
            let _e564 = base;
            let _e566 = base;
            if (dot(_e564.xyz, _e566.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e570 = base;
    out_color = _e570;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    main_1();
    let _e11 = out_color;
    return _e11;
}
