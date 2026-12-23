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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(0) override alpha_test_func: i32 = 0i;
override override_type_6_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_6_1: bool = (alpha_test_func == 2i);
override override_type_6_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_6_3: bool = (alpha_test_func == 1i);
override override_type_6_4: bool = (alpha_test_func == 2i);
override override_type_6_5: bool = (alpha_test_func == 3i);
override override_type_6_6: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_7: bool = (acff == 1i);
override override_type_6_8: bool = (acff == 2i);
override override_type_6_9: bool = (acff == 3i);
override override_type_6_10: bool = (acff == 1i);
override override_type_6_11: bool = (acff == 2i);
override override_type_6_12: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_13: bool = (discard_mode == 1i);
override override_type_6_14: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e138 = (*sceneColor)[0u];
    let _e140 = (*sceneColor)[1u];
    let _e142 = (*sceneColor)[2u];
    let _e147 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e138, max(_e140, _e142)), 0f, 1f), 0f, 0f, clamp(_e147, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e140 = (*alpha);
        let _e143 = span;
        return clamp((abs((_e140 - alpha_test_value)) / _e143), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e146 = (*alpha);
            return clamp(((alpha_test_value - _e146) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e151 = (*alpha);
                return clamp(((_e151 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e138 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e138 + 0.5f));
    let _e143 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e145 = fogType;
    let _e148 = fogType;
    return (((_e143 > 0.5f) && (_e145 >= 1i)) && (_e148 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e138 = wired_advanced_fog_enabled_u0028_();
    if !(_e138) {
        return 0f;
    }
    let _e141 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e141, 0.000001f));
    let _e146 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e146 + 0.5f));
    let _e149 = fogType_1;
    if (_e149 == 1i) {
        let _e153 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e153 <= 0f) {
            return 0f;
        }
        let _e155 = viewDepth;
        let _e158 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e155 / _e158), 0f, 1f);
    }
    let _e163 = unnamed.advancedFogColorDensity[3u];
    let _e165 = viewDepth;
    opticalDepth = (max(_e163, 0f) * _e165);
    let _e167 = fogType_1;
    if (_e167 == 2i) {
        let _e169 = opticalDepth;
        return clamp((1f - exp(-(_e169))), 0f, 1f);
    }
    let _e174 = opticalDepth;
    let _e175 = opticalDepth;
    return clamp((1f - exp(-((_e174 * _e175)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e138 = (*rgb);
    let _e141 = unnamed.worldLightParams[0u];
    boosted = (_e138 * _e141);
    let _e144 = boosted[0u];
    let _e146 = boosted[1u];
    let _e148 = boosted[2u];
    peak = max(_e144, max(_e146, _e148));
    let _e151 = peak;
    if (_e151 > 1f) {
        let _e153 = peak;
        let _e154 = boosted;
        boosted = (_e154 / vec3(_e153));
    }
    let _e157 = boosted;
    return _e157;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e139 = (*c);
    (*c) = max(_e139, vec3<f32>(0f, 0f, 0f));
    let _e141 = (*c);
    cutoff = (_e141 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e143 = (*c);
    lo = (_e143 / vec3(12.92f));
    let _e146 = (*c);
    hi = pow(((_e146 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e151 = hi;
    let _e152 = lo;
    let _e153 = cutoff;
    return mix(_e151, _e152, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e153));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e141 = (*role);
    let _e143 = (*role);
    let _e148 = unnamed.packed_indices[(_e141 / 4u)][(_e143 % 4u)];
    let _e151 = (*role);
    let _e153 = (*role);
    let _e158 = unnamed.packed_indices[(_e151 / 4u)][(_e153 % 4u)];
    let _e163 = (*uv);
    let _e164 = textureSample(wired_bindless_images[(_e148 & 4095u)], wired_bindless_samplers[((_e158 >> bitcast<u32>(12i)) & 255u)], _e163);
    c_1 = _e164;
    let _e165 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e165))) == 0i) {
        let _e170 = c_1;
        param = _e170.xyz;
        let _e172 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e172.x;
        c_1[1u] = _e172.y;
        c_1[2u] = _e172.z;
    }
    let _e179 = (*slot);
    if (lightmap_slot == (_e179 + 1i)) {
        let _e182 = c_1;
        param_1 = _e182.xyz;
        let _e184 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e184.x;
        c_1[1u] = _e184.y;
        c_1[2u] = _e184.z;
    }
    let _e191 = c_1;
    return _e191;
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
    var denom: f32;
    var phase: f32;
    var phi_715_: bool;

    let _e203 = (*lower);
    lo_1 = _e203.xyz;
    let _e205 = (*upper);
    hi_1 = _e205.xyz;
    let _e207 = (*ray);
    let _e210 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e207)) / max(abs(_e210), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e214 = lo_1;
    let _e215 = (*eye);
    let _e217 = inv;
    a = ((_e214 - _e215) * _e217);
    let _e219 = hi_1;
    let _e220 = (*eye);
    let _e222 = inv;
    b = ((_e219 - _e220) * _e222);
    let _e224 = a;
    let _e225 = b;
    nearT = min(_e224, _e225);
    let _e227 = a;
    let _e228 = b;
    farT = max(_e227, _e228);
    let _e231 = nearT[0u];
    let _e233 = nearT[1u];
    let _e235 = nearT[2u];
    enter = max(0f, max(_e231, max(_e233, _e235)));
    let _e240 = farT[0u];
    let _e242 = farT[1u];
    let _e244 = farT[2u];
    leave = min(1f, min(_e240, min(_e242, _e244)));
    let _e248 = leave;
    let _e249 = enter;
    if (_e248 <= _e249) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e252 = (*lower)[3u];
    let _e254 = scale;
    p = floor((vec4(_e252) / _e254));
    let _e258 = (*upper)[3u];
    let _e260 = scale;
    q = floor((vec4(_e258) / _e260));
    let _e263 = p;
    let _e264 = p;
    p = ((_e263 - (floor((_e264 / vec4(64f))) * 64f)) / vec4(63f));
    let _e272 = q;
    let _e273 = q;
    q = ((_e272 - (floor((_e273 / vec4(64f))) * 64f)) / vec4(63f));
    let _e281 = hi_1;
    let _e282 = lo_1;
    extent = ((_e281 - _e282) + vec3<f32>(0f, 0f, 128f));
    let _e285 = lo_1;
    let _e286 = p;
    let _e288 = extent;
    lightA = (_e285 + (_e286.xyz * _e288));
    let _e291 = lo_1;
    let _e292 = q;
    let _e294 = extent;
    lightB = (_e291 + (_e292.xyz * _e294));
    let _e298 = hi_1[2u];
    let _e300 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e298 - _e300) * 0.4f)));
    let _e305 = (*ray);
    distanceToSurface = max(length(_e305), 0.0001f);
    let _e308 = (*ray);
    let _e309 = distanceToSurface;
    direction = (_e308 / vec3(_e309));
    let _e312 = leave;
    let _e313 = enter;
    strideT = ((_e312 - _e313) * 0.25f);
    let _e316 = distanceToSurface;
    let _e317 = strideT;
    let _e319 = (*extinction);
    stepStops = ((_e316 * _e317) * _e319);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e321 = lo_1;
    let _e322 = (*lamp);
    let _e325 = (*lamp)[3u];
    gridLo = max(_e321, (_e322.xyz - vec3(_e325)));
    let _e329 = hi_1;
    let _e330 = (*lamp);
    let _e333 = (*lamp)[3u];
    gridHi = min(_e329, (_e330.xyz + vec3(_e333)));
    let _e337 = gridHi;
    let _e338 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e337 - _e338), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e342 = i;
        if (_e342 < 4i) {
            let _e344 = (*eye);
            let _e345 = (*ray);
            let _e346 = enter;
            let _e347 = i;
            let _e350 = strideT;
            pos = (_e344 + (_e345 * (_e346 + ((f32(_e347) + 0.5f) * _e350))));
            let _e356 = hi_1[2u];
            let _e358 = pos[2u];
            height = max((_e356 - _e358), 0f);
            let _e361 = pos;
            fold = sin(dot(_e361, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e364 = fold;
            let _e365 = pos;
            let _e367 = fold;
            strata = (_e364 * sin((dot(_e365, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e367)));
            let _e371 = height;
            let _e372 = strata;
            layer = max(0f, (_e371 * (1f + (0.32f * _e372))));
            let _e377 = edge;
            let _e378 = layer;
            let _e380 = height;
            let _e386 = strata;
            density = ((smoothstep(0f, _e377, _e378) * (0.78f + (0.42f * min((_e380 / 64f), 1f)))) * (1f + (0.22f * _e386)));
            let _e390 = transmission;
            let _e391 = stepStops;
            let _e393 = density;
            nextT = (_e390 * exp2((-(_e391) * _e393)));
            let _e397 = lightA;
            let _e398 = pos;
            da = (_e397 - _e398);
            let _e400 = lightB;
            let _e401 = pos;
            db = (_e400 - _e401);
            let _e403 = da;
            let _e404 = da;
            fallA = (16384f / (16384f + dot(_e403, _e404)));
            let _e408 = db;
            let _e409 = db;
            fallB = (16384f / (16384f + dot(_e408, _e409)));
            let _e414 = p[3u];
            let _e415 = fallA;
            let _e417 = direction;
            let _e418 = da;
            let _e421 = fallA;
            let _e428 = q[3u];
            let _e429 = fallB;
            let _e431 = direction;
            let _e432 = db;
            let _e435 = fallB;
            direct = (((_e414 * _e415) * (1f + (((0.65f * dot(_e417, _e418)) * sqrt(_e421)) / 128f))) + ((_e428 * _e429) * (1f + (((0.65f * dot(_e431, _e432)) * sqrt(_e435)) / 128f))));
            let _e443 = p[3u];
            let _e445 = q[3u];
            let _e449 = direct;
            source = ((1f - (0.12f * max(_e443, _e445))) + (1.1f * _e449));
            let _e452 = transmission;
            let _e453 = nextT;
            let _e455 = source;
            let _e457 = scatter;
            scatter = (_e457 + ((_e452 - _e453) * _e455));
            let _e459 = (*lamp);
            let _e461 = pos;
            toLamp = (_e459.xyz - _e461);
            let _e463 = toLamp;
            let _e464 = toLamp;
            d2_ = dot(_e463, _e464);
            let _e467 = (*lamp)[3u];
            let _e468 = (_e467 > 0f);
            phi_715_ = _e468;
            if _e468 {
                let _e469 = d2_;
                let _e471 = (*lamp)[3u];
                let _e473 = (*lamp)[3u];
                phi_715_ = (_e469 < (_e471 * _e473));
            }
            let _e477 = phi_715_;
            if _e477 {
                let _e478 = pos;
                let _e479 = gridLo;
                let _e481 = gridScale;
                uv_1 = clamp((((_e478 - _e479) * _e481) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e485 = uv_1;
                cell = min(floor(_e485), vec3<f32>(6f, 6f, 1f));
                let _e488 = uv_1;
                let _e489 = cell;
                w = (_e488 - _e489);
                let _e492 = cell[0u];
                x = i32(_e492);
                let _e494 = x;
                if (_e494 < 4i) {
                    let _e496 = x;
                    let _e499 = (*maskA)[(_e496 & 3i)];
                    local = _e499;
                } else {
                    let _e500 = x;
                    let _e503 = (*maskB)[(_e500 & 3i)];
                    local = _e503;
                }
                let _e504 = local;
                a0_ = _e504;
                let _e505 = x;
                if (_e505 < 3i) {
                    let _e507 = x;
                    let _e511 = (*maskA)[((_e507 + 1i) & 3i)];
                    local_1 = _e511;
                } else {
                    let _e512 = x;
                    let _e516 = (*maskB)[((_e512 + 1i) & 3i)];
                    local_1 = _e516;
                }
                let _e517 = local_1;
                a1_ = _e517;
                let _e518 = a0_;
                let _e519 = a1_;
                let _e520 = a0_;
                let _e521 = a1_;
                let _e524 = cell[1u];
                let _e527 = cell[2u];
                packedBits = ((vec4<f32>(_e518, _e519, _e520, _e521) * exp2((-(_e524) - (8f * _e527)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e533 = packedBits;
                bits = floor(_e533);
                let _e535 = bits;
                shifted = floor((_e535 * 0.5f));
                let _e538 = bits;
                let _e539 = shifted;
                let _e542 = shifted;
                let _e543 = shifted;
                let _e549 = w[1u];
                vis = mix((_e538 - (_e539 * 2f)), (_e542 - (floor((_e543 * 0.5f)) * 2f)), vec4(_e549));
                let _e552 = vis;
                let _e554 = vis;
                let _e557 = w[0u];
                slices = mix(_e552.xz, _e554.yw, vec2(_e557));
                let _e561 = slices[0u];
                let _e563 = slices[1u];
                let _e565 = w[2u];
                visibility = mix(_e561, _e563, _e565);
                let _e567 = d2_;
                let _e569 = (*lamp)[3u];
                let _e571 = (*lamp)[3u];
                radial = (1f - (_e567 / (_e569 * _e571)));
                let _e575 = direction;
                let _e576 = toLamp;
                let _e578 = d2_;
                mu = (dot(_e575, _e576) / sqrt((_e578 + 64f)));
                let _e582 = mu;
                denom = (1.2025f - (0.9f * _e582));
                let _e585 = denom;
                let _e586 = denom;
                phase = (0.7975f / (_e585 * sqrt(_e586)));
                let _e590 = transmission;
                let _e591 = nextT;
                let _e593 = visibility;
                let _e595 = radial;
                let _e597 = radial;
                let _e599 = phase;
                let _e601 = shaft;
                shaft = (_e601 + (((((_e590 - _e591) * _e593) * _e595) * _e597) * _e599));
            }
            let _e603 = nextT;
            transmission = _e603;
            continue;
        } else {
            break;
        }
        continuing {
            let _e604 = i;
            i = (_e604 + 1i);
        }
    }
    let _e606 = transmission;
    let _e607 = scatter;
    let _e608 = shaft;
    return vec3<f32>(_e606, _e607, _e608);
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
    var sampledColor0_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_13: f32;
    var param_14: f32;
    var param_15: vec4<f32>;
    var phi_1041_: bool;

    let _e162 = unnamed.fogEyeT[3u];
    if (_e162 > 0f) {
        let _e164 = fog_tex_coord_1;
        let _e166 = unnamed.fogEyeT;
        let _e170 = unnamed.fogEyeT;
        param_2 = _e170.xyz;
        param_3 = (_e164 - _e166.xyz);
        let _e173 = unnamed.fogDistanceVector;
        param_4 = _e173;
        let _e175 = unnamed.fogDepthVector;
        param_5 = _e175;
        let _e178 = unnamed.fogEyeT[3u];
        param_6 = _e178;
        let _e180 = unnamed.fogLamp;
        param_7 = _e180;
        let _e182 = unnamed.fogMaskA;
        param_8 = _e182;
        let _e184 = unnamed.fogMaskB;
        param_9 = _e184;
        let _e185 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e185;
        let _e187 = transfer[0u];
        opacity = (1f - _e187);
        let _e190 = unnamed.fogColor;
        let _e193 = transfer[1u];
        let _e196 = unnamed.fogRgb;
        let _e199 = transfer[2u];
        let _e202 = opacity;
        let _e205 = (((_e190.xyz * _e193) + (_e196.xyz * _e199)) / vec3(max(_e202, 0.000001f)));
        let _e206 = opacity;
        let _e209 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e205.x, _e205.y, _e205.z, (_e206 * _e209));
    } else {
        let _e218 = unnamed.packed_indices[0i][3u];
        let _e224 = unnamed.packed_indices[0i][3u];
        let _e229 = fog_tex_coord_1;
        let _e231 = textureSample(wired_bindless_images[(_e218 & 4095u)], wired_bindless_samplers[((_e224 >> bitcast<u32>(12i)) & 255u)], _e229.xy);
        let _e233 = unnamed.fogColor;
        fog = (_e231 * _e233);
    }
    param_10 = 0u;
    let _e235 = frag_tex_coord0_1;
    param_11 = _e235;
    param_12 = 0i;
    let _e236 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e236;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e241 = sampledColor0_;
    let _e242 = frag_color;
    color0_ = (_e241 * _e242);
    let _e244 = color0_;
    base = _e244;
    if override_type_6_3 {
        let _e246 = color0_[3u];
        if (_e246 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e249 = color0_[3u];
            if (_e249 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e252 = color0_[3u];
                if (_e252 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e254 = color0_;
    base = _e254;
    phi_1041_ = override_type_6_6;
    if override_type_6_6 {
        let _e256 = unnamed.worldLightParams;
        phi_1041_ = any((_e256.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e261 = phi_1041_;
    if _e261 {
        let _e264 = unnamed.worldLightParams[1u];
        wetness = clamp(_e264, 0f, 1f);
        let _e268 = unnamed.worldLightParams[2u];
        frost = clamp(_e268, 0f, 1f);
        let _e270 = base;
        luminance = dot(_e270.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e273 = wetness;
        let _e275 = base;
        let _e277 = (_e275.xyz * mix(1f, 0.82f, _e273));
        base[0u] = _e277.x;
        base[1u] = _e277.y;
        base[2u] = _e277.z;
        let _e284 = base;
        let _e286 = luminance;
        let _e288 = luminance;
        let _e290 = luminance;
        let _e292 = frost;
        let _e295 = mix(_e284.xyz, vec3<f32>((_e286 * 0.88f), (_e288 * 0.94f), _e290), vec3((_e292 * 0.55f)));
        base[0u] = _e295.x;
        base[1u] = _e295.y;
        base[2u] = _e295.z;
    }
    let _e304 = unnamed.materialFactors[0u];
    if (_e304 >= 0f) {
        let _e307 = unnamed.materialBaseColor;
        let _e308 = base;
        base = (_e308 * _e307);
    }
    let _e310 = color0_;
    let _e313 = unnamed.emissionRadiance;
    let _e316 = base;
    let _e318 = (_e316.xyz + (_e310.xyz * _e313.xyz));
    base[0u] = _e318.x;
    base[1u] = _e318.y;
    base[2u] = _e318.z;
    let _e325 = wired_advanced_fog_enabled_u0028_();
    if _e325 {
        let _e326 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e326;
        if override_type_6_7 {
            let _e327 = fogAmount;
            let _e329 = base;
            let _e331 = (_e329.xyz * (1f - _e327));
            base[0u] = _e331.x;
            base[1u] = _e331.y;
            base[2u] = _e331.z;
        } else {
            if override_type_6_8 {
                let _e338 = fogAmount;
                let _e340 = base;
                base = (_e340 * (1f - _e338));
            } else {
                if override_type_6_9 {
                    let _e342 = fogAmount;
                    let _e345 = base[3u];
                    base[3u] = (_e345 * (1f - _e342));
                } else {
                    let _e348 = base;
                    let _e351 = unnamed.advancedFogColorDensity;
                    let _e353 = fogAmount;
                    let _e355 = mix(_e348.xyz, _e351.xyz, vec3(_e353));
                    base[0u] = _e355.x;
                    base[1u] = _e355.y;
                    base[2u] = _e355.z;
                }
            }
        }
    } else {
        if override_type_6_10 {
            let _e362 = base;
            let _e365 = fog[3u];
            let _e367 = (_e362.xyz * (1f - _e365));
            base[0u] = _e367.x;
            base[1u] = _e367.y;
            base[2u] = _e367.z;
        } else {
            if override_type_6_11 {
                let _e374 = base;
                let _e376 = fog[3u];
                base = (_e374 * (1f - _e376));
            } else {
                if override_type_6_12 {
                    let _e380 = base[3u];
                    let _e382 = fog[3u];
                    base[3u] = (_e380 * (1f - _e382));
                } else {
                    let _e386 = base;
                    let _e387 = fog;
                    let _e389 = fog[3u];
                    base = mix(_e386, _e387, vec4(_e389));
                }
            }
        }
    }
    if override_type_6_13 {
        let _e393 = base[3u];
        if (_e393 == 0f) {
            discard;
        }
    } else {
        if override_type_6_14 {
            let _e395 = base;
            let _e397 = base;
            if (dot(_e395.xyz, _e397.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e401 = base;
    out_color = _e401;
    let _e403 = color0_[3u];
    param_13 = _e403;
    let _e404 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_13));
    param_14 = _e404;
    let _e405 = base;
    param_15 = _e405;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_14), (&param_15));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
