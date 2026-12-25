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
@id(10) override acff: i32 = 0i;
override override_type_5_4: bool = (acff == 1i);
override override_type_5_5: bool = (acff == 2i);
override override_type_5_6: bool = (acff == 3i);
override override_type_5_7: bool = (acff == 1i);
override override_type_5_8: bool = (acff == 2i);
override override_type_5_9: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_10: bool = (discard_mode == 1i);
override override_type_5_11: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e132 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e132 + 0.5f));
    let _e137 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e139 = fogType;
    let _e142 = fogType;
    return (((_e137 > 0.5f) && (_e139 >= 1i)) && (_e142 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e132 = wired_advanced_fog_enabled_u0028_();
    if !(_e132) {
        return 0f;
    }
    let _e135 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e135, 0.000001f));
    let _e140 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e140 + 0.5f));
    let _e143 = fogType_1;
    if (_e143 == 1i) {
        let _e147 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e147 <= 0f) {
            return 0f;
        }
        let _e149 = viewDepth;
        let _e152 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e149 / _e152), 0f, 1f);
    }
    let _e157 = unnamed.advancedFogColorDensity[3u];
    let _e159 = viewDepth;
    opticalDepth = (max(_e157, 0f) * _e159);
    let _e161 = fogType_1;
    if (_e161 == 2i) {
        let _e163 = opticalDepth;
        return clamp((1f - exp(-(_e163))), 0f, 1f);
    }
    let _e168 = opticalDepth;
    let _e169 = opticalDepth;
    return clamp((1f - exp(-((_e168 * _e169)))), 0f, 1f);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e137 = (*position);
    let _e138 = (*anchor);
    delta = (_e137 - _e138.xyz);
    let _e141 = (*axis);
    let _e142 = (*normal);
    facing = max(dot(_e141, _e142), 0f);
    let _e145 = facing;
    let _e146 = delta;
    let _e147 = delta;
    let _e150 = (*anchor)[3u];
    w = (_e145 / (1f + (dot(_e146, _e147) * _e150)));
    let _e154 = (*irradiance);
    let _e159 = w;
    let _e160 = w;
    return (vec4<f32>(_e154.x, _e154.y, _e154.z, 1f) * (_e159 * _e160));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e132 = (*rgb);
    let _e135 = unnamed.worldLightParams[0u];
    boosted = (_e132 * _e135);
    let _e138 = boosted[0u];
    let _e140 = boosted[1u];
    let _e142 = boosted[2u];
    peak = max(_e138, max(_e140, _e142));
    let _e145 = peak;
    if (_e145 > 1f) {
        let _e147 = peak;
        let _e148 = boosted;
        boosted = (_e148 / vec3(_e147));
    }
    let _e151 = boosted;
    return _e151;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e133 = (*c);
    (*c) = max(_e133, vec3<f32>(0f, 0f, 0f));
    let _e135 = (*c);
    cutoff = (_e135 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e137 = (*c);
    lo = (_e137 / vec3(12.92f));
    let _e140 = (*c);
    hi = pow(((_e140 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e145 = hi;
    let _e146 = lo;
    let _e147 = cutoff;
    return mix(_e145, _e146, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e147));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e135 = (*role);
    let _e137 = (*role);
    let _e142 = unnamed.packed_indices[(_e135 / 4u)][(_e137 % 4u)];
    let _e145 = (*role);
    let _e147 = (*role);
    let _e152 = unnamed.packed_indices[(_e145 / 4u)][(_e147 % 4u)];
    let _e157 = (*uv);
    let _e158 = textureSample(wired_bindless_images[(_e142 & 4095u)], wired_bindless_samplers[((_e152 >> bitcast<u32>(12i)) & 255u)], _e157);
    c_1 = _e158;
    let _e159 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e159))) == 0i) {
        let _e164 = c_1;
        param = _e164.xyz;
        let _e166 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e166.x;
        c_1[1u] = _e166.y;
        c_1[2u] = _e166.z;
    }
    let _e173 = (*slot);
    if (lightmap_slot == (_e173 + 1i)) {
        let _e176 = c_1;
        param_1 = _e176.xyz;
        let _e178 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e178.x;
        c_1[1u] = _e178.y;
        c_1[2u] = _e178.z;
    }
    let _e185 = c_1;
    return _e185;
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
    var phi_687_: bool;

    let _e197 = (*lower);
    lo_1 = _e197.xyz;
    let _e199 = (*upper);
    hi_1 = _e199.xyz;
    let _e201 = (*ray);
    let _e204 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e201)) / max(abs(_e204), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e208 = lo_1;
    let _e209 = (*eye);
    let _e211 = inv;
    a = ((_e208 - _e209) * _e211);
    let _e213 = hi_1;
    let _e214 = (*eye);
    let _e216 = inv;
    b = ((_e213 - _e214) * _e216);
    let _e218 = a;
    let _e219 = b;
    nearT = min(_e218, _e219);
    let _e221 = a;
    let _e222 = b;
    farT = max(_e221, _e222);
    let _e225 = nearT[0u];
    let _e227 = nearT[1u];
    let _e229 = nearT[2u];
    enter = max(0f, max(_e225, max(_e227, _e229)));
    let _e234 = farT[0u];
    let _e236 = farT[1u];
    let _e238 = farT[2u];
    leave = min(1f, min(_e234, min(_e236, _e238)));
    let _e242 = leave;
    let _e243 = enter;
    if (_e242 <= _e243) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e246 = (*lower)[3u];
    let _e248 = scale;
    p = floor((vec4(_e246) / _e248));
    let _e252 = (*upper)[3u];
    let _e254 = scale;
    q = floor((vec4(_e252) / _e254));
    let _e257 = p;
    let _e258 = p;
    p = ((_e257 - (floor((_e258 / vec4(64f))) * 64f)) / vec4(63f));
    let _e266 = q;
    let _e267 = q;
    q = ((_e266 - (floor((_e267 / vec4(64f))) * 64f)) / vec4(63f));
    let _e275 = hi_1;
    let _e276 = lo_1;
    extent = ((_e275 - _e276) + vec3<f32>(0f, 0f, 128f));
    let _e279 = lo_1;
    let _e280 = p;
    let _e282 = extent;
    lightA = (_e279 + (_e280.xyz * _e282));
    let _e285 = lo_1;
    let _e286 = q;
    let _e288 = extent;
    lightB = (_e285 + (_e286.xyz * _e288));
    let _e292 = hi_1[2u];
    let _e294 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e292 - _e294) * 0.4f)));
    let _e299 = (*ray);
    distanceToSurface = max(length(_e299), 0.0001f);
    let _e302 = (*ray);
    let _e303 = distanceToSurface;
    direction = (_e302 / vec3(_e303));
    let _e306 = leave;
    let _e307 = enter;
    strideT = ((_e306 - _e307) * 0.25f);
    let _e310 = distanceToSurface;
    let _e311 = strideT;
    let _e313 = (*extinction);
    stepStops = ((_e310 * _e311) * _e313);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e315 = lo_1;
    let _e316 = (*lamp);
    let _e319 = (*lamp)[3u];
    gridLo = max(_e315, (_e316.xyz - vec3(_e319)));
    let _e323 = hi_1;
    let _e324 = (*lamp);
    let _e327 = (*lamp)[3u];
    gridHi = min(_e323, (_e324.xyz + vec3(_e327)));
    let _e331 = gridHi;
    let _e332 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e331 - _e332), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e336 = i;
        if (_e336 < 4i) {
            let _e338 = (*eye);
            let _e339 = (*ray);
            let _e340 = enter;
            let _e341 = i;
            let _e344 = strideT;
            pos = (_e338 + (_e339 * (_e340 + ((f32(_e341) + 0.5f) * _e344))));
            let _e350 = hi_1[2u];
            let _e352 = pos[2u];
            height = max((_e350 - _e352), 0f);
            let _e355 = pos;
            fold = sin(dot(_e355, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e358 = fold;
            let _e359 = pos;
            let _e361 = fold;
            strata = (_e358 * sin((dot(_e359, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e361)));
            let _e365 = height;
            let _e366 = strata;
            layer = max(0f, (_e365 * (1f + (0.32f * _e366))));
            let _e371 = edge;
            let _e372 = layer;
            let _e374 = height;
            let _e380 = strata;
            density = ((smoothstep(0f, _e371, _e372) * (0.78f + (0.42f * min((_e374 / 64f), 1f)))) * (1f + (0.22f * _e380)));
            let _e384 = transmission;
            let _e385 = stepStops;
            let _e387 = density;
            nextT = (_e384 * exp2((-(_e385) * _e387)));
            let _e391 = lightA;
            let _e392 = pos;
            da = (_e391 - _e392);
            let _e394 = lightB;
            let _e395 = pos;
            db = (_e394 - _e395);
            let _e397 = da;
            let _e398 = da;
            fallA = (16384f / (16384f + dot(_e397, _e398)));
            let _e402 = db;
            let _e403 = db;
            fallB = (16384f / (16384f + dot(_e402, _e403)));
            let _e408 = p[3u];
            let _e409 = fallA;
            let _e411 = direction;
            let _e412 = da;
            let _e415 = fallA;
            let _e422 = q[3u];
            let _e423 = fallB;
            let _e425 = direction;
            let _e426 = db;
            let _e429 = fallB;
            direct = (((_e408 * _e409) * (1f + (((0.65f * dot(_e411, _e412)) * sqrt(_e415)) / 128f))) + ((_e422 * _e423) * (1f + (((0.65f * dot(_e425, _e426)) * sqrt(_e429)) / 128f))));
            let _e437 = p[3u];
            let _e439 = q[3u];
            let _e443 = direct;
            source = ((1f - (0.12f * max(_e437, _e439))) + (1.1f * _e443));
            let _e446 = transmission;
            let _e447 = nextT;
            let _e449 = source;
            let _e451 = scatter;
            scatter = (_e451 + ((_e446 - _e447) * _e449));
            let _e453 = (*lamp);
            let _e455 = pos;
            toLamp = (_e453.xyz - _e455);
            let _e457 = toLamp;
            let _e458 = toLamp;
            d2_ = dot(_e457, _e458);
            let _e461 = (*lamp)[3u];
            let _e462 = (_e461 > 0f);
            phi_687_ = _e462;
            if _e462 {
                let _e463 = d2_;
                let _e465 = (*lamp)[3u];
                let _e467 = (*lamp)[3u];
                phi_687_ = (_e463 < (_e465 * _e467));
            }
            let _e471 = phi_687_;
            if _e471 {
                let _e472 = pos;
                let _e473 = gridLo;
                let _e475 = gridScale;
                uv_1 = clamp((((_e472 - _e473) * _e475) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e479 = uv_1;
                cell = min(floor(_e479), vec3<f32>(6f, 6f, 1f));
                let _e482 = uv_1;
                let _e483 = cell;
                w_1 = (_e482 - _e483);
                let _e486 = cell[0u];
                x = i32(_e486);
                let _e488 = x;
                if (_e488 < 4i) {
                    let _e490 = x;
                    let _e493 = (*maskA)[(_e490 & 3i)];
                    local = _e493;
                } else {
                    let _e494 = x;
                    let _e497 = (*maskB)[(_e494 & 3i)];
                    local = _e497;
                }
                let _e498 = local;
                a0_ = _e498;
                let _e499 = x;
                if (_e499 < 3i) {
                    let _e501 = x;
                    let _e505 = (*maskA)[((_e501 + 1i) & 3i)];
                    local_1 = _e505;
                } else {
                    let _e506 = x;
                    let _e510 = (*maskB)[((_e506 + 1i) & 3i)];
                    local_1 = _e510;
                }
                let _e511 = local_1;
                a1_ = _e511;
                let _e512 = a0_;
                let _e513 = a1_;
                let _e514 = a0_;
                let _e515 = a1_;
                let _e518 = cell[1u];
                let _e521 = cell[2u];
                packedBits = ((vec4<f32>(_e512, _e513, _e514, _e515) * exp2((-(_e518) - (8f * _e521)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e527 = packedBits;
                bits = floor(_e527);
                let _e529 = bits;
                shifted = floor((_e529 * 0.5f));
                let _e532 = bits;
                let _e533 = shifted;
                let _e536 = shifted;
                let _e537 = shifted;
                let _e543 = w_1[1u];
                vis = mix((_e532 - (_e533 * 2f)), (_e536 - (floor((_e537 * 0.5f)) * 2f)), vec4(_e543));
                let _e546 = vis;
                let _e548 = vis;
                let _e551 = w_1[0u];
                slices = mix(_e546.xz, _e548.yw, vec2(_e551));
                let _e555 = slices[0u];
                let _e557 = slices[1u];
                let _e559 = w_1[2u];
                visibility = mix(_e555, _e557, _e559);
                let _e561 = d2_;
                let _e563 = (*lamp)[3u];
                let _e565 = (*lamp)[3u];
                radial = (1f - (_e561 / (_e563 * _e565)));
                let _e569 = direction;
                let _e570 = toLamp;
                let _e572 = d2_;
                mu = (dot(_e569, _e570) / sqrt((_e572 + 64f)));
                let _e576 = mu;
                denom = (1.2025f - (0.9f * _e576));
                let _e579 = denom;
                let _e580 = denom;
                phase = (0.7975f / (_e579 * sqrt(_e580)));
                let _e584 = transmission;
                let _e585 = nextT;
                let _e587 = visibility;
                let _e589 = radial;
                let _e591 = radial;
                let _e593 = phase;
                let _e595 = shaft;
                shaft = (_e595 + (((((_e584 - _e585) * _e587) * _e589) * _e591) * _e593));
            }
            let _e597 = nextT;
            transmission = _e597;
            continue;
        } else {
            break;
        }
        continuing {
            let _e598 = i;
            i = (_e598 + 1i);
        }
    }
    let _e600 = transmission;
    let _e601 = scatter;
    let _e602 = shaft;
    return vec3<f32>(_e600, _e601, _e602);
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
    var fogAmount: f32;
    var phi_1145_: bool;

    let _e164 = unnamed.fogEyeT[3u];
    if (_e164 > 0f) {
        let _e166 = fog_tex_coord_1;
        let _e168 = unnamed.fogEyeT;
        let _e172 = unnamed.fogEyeT;
        param_2 = _e172.xyz;
        param_3 = (_e166 - _e168.xyz);
        let _e175 = unnamed.fogDistanceVector;
        param_4 = _e175;
        let _e177 = unnamed.fogDepthVector;
        param_5 = _e177;
        let _e180 = unnamed.fogEyeT[3u];
        param_6 = _e180;
        let _e182 = unnamed.fogLamp;
        param_7 = _e182;
        let _e184 = unnamed.fogMaskA;
        param_8 = _e184;
        let _e186 = unnamed.fogMaskB;
        param_9 = _e186;
        let _e187 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e187;
        let _e189 = transfer[0u];
        opacity = (1f - _e189);
        let _e192 = unnamed.fogColor;
        let _e195 = transfer[1u];
        let _e198 = unnamed.fogRgb;
        let _e201 = transfer[2u];
        let _e204 = opacity;
        let _e207 = (((_e192.xyz * _e195) + (_e198.xyz * _e201)) / vec3(max(_e204, 0.000001f)));
        let _e208 = opacity;
        let _e211 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e207.x, _e207.y, _e207.z, (_e208 * _e211));
    } else {
        let _e220 = unnamed.packed_indices[0i][3u];
        let _e226 = unnamed.packed_indices[0i][3u];
        let _e231 = fog_tex_coord_1;
        let _e233 = textureSample(wired_bindless_images[(_e220 & 4095u)], wired_bindless_samplers[((_e226 >> bitcast<u32>(12i)) & 255u)], _e231.xy);
        let _e235 = unnamed.fogColor;
        fog = (_e233 * _e235);
    }
    let _e237 = frag_color0In_1;
    param_10 = _e237.xyz;
    let _e239 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e241 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e239.x, _e239.y, _e239.z, _e241);
    param_11 = 0u;
    let _e246 = frag_tex_coord0_1;
    param_12 = _e246;
    param_13 = 0i;
    let _e247 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e247;
    let _e248 = sampledColor0_;
    let _e249 = frag_color0_;
    color0_ = (_e248 * _e249);
    let _e253 = unnamed.emissionRadiance[3u];
    if (_e253 == 1f) {
        let _e257 = unnamed._pad_to_fog_light[13i];
        let _e258 = _e257.xyz;
        let _e261 = unnamed._pad_to_fog_light[14i];
        let _e262 = _e261.xyz;
        let _e265 = unnamed._pad_to_fog_light[15i];
        let _e266 = _e265.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e258.x, _e258.y, _e258.z), vec3<f32>(_e262.x, _e262.y, _e262.z), vec3<f32>(_e266.x, _e266.y, _e266.z));
        let _e280 = basis;
        let _e281 = modelPosition_1;
        position_1 = (_e280 * _e281);
        let _e283 = position_1;
        let _e284 = dpdx(_e283);
        let _e285 = position_1;
        let _e286 = dpdy(_e285);
        n = cross(_e284, _e286);
        let _e288 = n;
        let _e289 = n;
        let _e293 = n;
        n = (_e293 * inverseSqrt(max(dot(_e288, _e289), 0.00000000000000000001f)));
        let _e295 = n;
        let _e298 = unnamed._pad_to_fog_light[16i];
        let _e300 = position_1;
        if (dot(_e295, (_e298.xyz - _e300)) < 0f) {
            let _e304 = n;
            n = -(_e304);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i_1 = 1i;
        loop {
            let _e306 = i_1;
            if (_e306 < 13i) {
                let _e308 = i_1;
                let _e312 = unnamed._pad_to_fog_light[_e308][3u];
                if (_e312 <= 0f) {
                    break;
                }
                let _e314 = i_1;
                let _e315 = i_1;
                let _e317 = i_1;
                let _e321 = unnamed._pad_to_fog_light[_e314];
                param_14 = _e321;
                let _e324 = unnamed._pad_to_fog_light[(_e315 + 1i)];
                param_15 = _e324.xyz;
                let _e328 = unnamed._pad_to_fog_light[(_e317 + 2i)];
                param_16 = _e328.xyz;
                let _e330 = position_1;
                param_17 = _e330;
                let _e331 = n;
                param_18 = _e331;
                let _e332 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_14), (&param_15), (&param_16), (&param_17), (&param_18));
                let _e333 = gi;
                gi = (_e333 + _e332);
                continue;
            } else {
                break;
            }
            continuing {
                let _e335 = i_1;
                i_1 = (_e335 + 3i);
            }
        }
        let _e337 = sampledColor0_;
        let _e339 = gi;
        let _e343 = gi[3u];
        let _e347 = color0_;
        let _e349 = (_e347.xyz + ((_e337.xyz * _e339.xyz) / vec3(max(1f, _e343))));
        color0_[0u] = _e349.x;
        color0_[1u] = _e349.y;
        color0_[2u] = _e349.z;
    }
    let _e356 = color0_;
    base = _e356;
    if override_type_5_ {
        let _e358 = color0_[3u];
        if (_e358 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_1 {
            let _e361 = color0_[3u];
            if (_e361 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_2 {
                let _e364 = color0_[3u];
                if (_e364 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e366 = color0_;
    base = _e366;
    phi_1145_ = override_type_5_3;
    if override_type_5_3 {
        let _e368 = unnamed.worldLightParams;
        phi_1145_ = any((_e368.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e373 = phi_1145_;
    if _e373 {
        let _e376 = unnamed.worldLightParams[1u];
        wetness = clamp(_e376, 0f, 1f);
        let _e380 = unnamed.worldLightParams[2u];
        frost = clamp(_e380, 0f, 1f);
        let _e382 = base;
        luminance = dot(_e382.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e385 = wetness;
        let _e387 = base;
        let _e389 = (_e387.xyz * mix(1f, 0.82f, _e385));
        base[0u] = _e389.x;
        base[1u] = _e389.y;
        base[2u] = _e389.z;
        let _e396 = base;
        let _e398 = luminance;
        let _e400 = luminance;
        let _e402 = luminance;
        let _e404 = frost;
        let _e407 = mix(_e396.xyz, vec3<f32>((_e398 * 0.88f), (_e400 * 0.94f), _e402), vec3((_e404 * 0.55f)));
        base[0u] = _e407.x;
        base[1u] = _e407.y;
        base[2u] = _e407.z;
    }
    let _e416 = unnamed.materialFactors[0u];
    if (_e416 >= 0f) {
        let _e419 = unnamed.materialBaseColor;
        let _e420 = base;
        base = (_e420 * _e419);
    }
    let _e422 = color0_;
    let _e425 = unnamed.emissionRadiance;
    let _e428 = base;
    let _e430 = (_e428.xyz + (_e422.xyz * _e425.xyz));
    base[0u] = _e430.x;
    base[1u] = _e430.y;
    base[2u] = _e430.z;
    let _e437 = wired_advanced_fog_enabled_u0028_();
    if _e437 {
        let _e438 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e438;
        if override_type_5_4 {
            let _e439 = fogAmount;
            let _e441 = base;
            let _e443 = (_e441.xyz * (1f - _e439));
            base[0u] = _e443.x;
            base[1u] = _e443.y;
            base[2u] = _e443.z;
        } else {
            if override_type_5_5 {
                let _e450 = fogAmount;
                let _e452 = base;
                base = (_e452 * (1f - _e450));
            } else {
                if override_type_5_6 {
                    let _e454 = fogAmount;
                    let _e457 = base[3u];
                    base[3u] = (_e457 * (1f - _e454));
                } else {
                    let _e460 = base;
                    let _e463 = unnamed.advancedFogColorDensity;
                    let _e465 = fogAmount;
                    let _e467 = mix(_e460.xyz, _e463.xyz, vec3(_e465));
                    base[0u] = _e467.x;
                    base[1u] = _e467.y;
                    base[2u] = _e467.z;
                }
            }
        }
    } else {
        if override_type_5_7 {
            let _e474 = base;
            let _e477 = fog[3u];
            let _e479 = (_e474.xyz * (1f - _e477));
            base[0u] = _e479.x;
            base[1u] = _e479.y;
            base[2u] = _e479.z;
        } else {
            if override_type_5_8 {
                let _e486 = base;
                let _e488 = fog[3u];
                base = (_e486 * (1f - _e488));
            } else {
                if override_type_5_9 {
                    let _e492 = base[3u];
                    let _e494 = fog[3u];
                    base[3u] = (_e492 * (1f - _e494));
                } else {
                    let _e498 = base;
                    let _e499 = fog;
                    let _e501 = fog[3u];
                    base = mix(_e498, _e499, vec4(_e501));
                }
            }
        }
    }
    if override_type_5_10 {
        let _e505 = base[3u];
        if (_e505 == 0f) {
            discard;
        }
    } else {
        if override_type_5_11 {
            let _e507 = base;
            let _e509 = base;
            if (dot(_e507.xyz, _e509.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e513 = base;
    out_color = _e513;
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
