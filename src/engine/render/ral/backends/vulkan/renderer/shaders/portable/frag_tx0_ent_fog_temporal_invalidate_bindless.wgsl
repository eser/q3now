enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    ent_color0_: vec4<f32>,
    ent_color1_: vec4<f32>,
    ent_color2_: vec4<f32>,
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
    let _e136 = (*sceneColor)[0u];
    let _e138 = (*sceneColor)[1u];
    let _e140 = (*sceneColor)[2u];
    let _e145 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e136, max(_e138, _e140)), 0f, 1f), 0f, 0f, clamp(_e145, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e138 = (*alpha);
        let _e141 = span;
        return clamp((abs((_e138 - alpha_test_value)) / _e141), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e144 = (*alpha);
            return clamp(((alpha_test_value - _e144) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e149 = (*alpha);
                return clamp(((_e149 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e136 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e136 + 0.5f));
    let _e141 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e143 = fogType;
    let _e146 = fogType;
    return (((_e141 > 0.5f) && (_e143 >= 1i)) && (_e146 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e136 = wired_advanced_fog_enabled_u0028_();
    if !(_e136) {
        return 0f;
    }
    let _e139 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e139, 0.000001f));
    let _e144 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e144 + 0.5f));
    let _e147 = fogType_1;
    if (_e147 == 1i) {
        let _e151 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e151 <= 0f) {
            return 0f;
        }
        let _e153 = viewDepth;
        let _e156 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e153 / _e156), 0f, 1f);
    }
    let _e161 = unnamed.advancedFogColorDensity[3u];
    let _e163 = viewDepth;
    opticalDepth = (max(_e161, 0f) * _e163);
    let _e165 = fogType_1;
    if (_e165 == 2i) {
        let _e167 = opticalDepth;
        return clamp((1f - exp(-(_e167))), 0f, 1f);
    }
    let _e172 = opticalDepth;
    let _e173 = opticalDepth;
    return clamp((1f - exp(-((_e172 * _e173)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e136 = (*rgb);
    let _e139 = unnamed.worldLightParams[0u];
    boosted = (_e136 * _e139);
    let _e142 = boosted[0u];
    let _e144 = boosted[1u];
    let _e146 = boosted[2u];
    peak = max(_e142, max(_e144, _e146));
    let _e149 = peak;
    if (_e149 > 1f) {
        let _e151 = peak;
        let _e152 = boosted;
        boosted = (_e152 / vec3(_e151));
    }
    let _e155 = boosted;
    return _e155;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e137 = (*c);
    (*c) = max(_e137, vec3<f32>(0f, 0f, 0f));
    let _e139 = (*c);
    cutoff = (_e139 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e141 = (*c);
    lo = (_e141 / vec3(12.92f));
    let _e144 = (*c);
    hi = pow(((_e144 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e149 = hi;
    let _e150 = lo;
    let _e151 = cutoff;
    return mix(_e149, _e150, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e151));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e139 = (*role);
    let _e141 = (*role);
    let _e146 = unnamed.packed_indices[(_e139 / 4u)][(_e141 % 4u)];
    let _e149 = (*role);
    let _e151 = (*role);
    let _e156 = unnamed.packed_indices[(_e149 / 4u)][(_e151 % 4u)];
    let _e161 = (*uv);
    let _e162 = textureSample(wired_bindless_images[(_e146 & 4095u)], wired_bindless_samplers[((_e156 >> bitcast<u32>(12i)) & 255u)], _e161);
    c_1 = _e162;
    let _e163 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e163))) == 0i) {
        let _e168 = c_1;
        param = _e168.xyz;
        let _e170 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e170.x;
        c_1[1u] = _e170.y;
        c_1[2u] = _e170.z;
    }
    let _e177 = (*slot);
    if (lightmap_slot == (_e177 + 1i)) {
        let _e180 = c_1;
        param_1 = _e180.xyz;
        let _e182 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e182.x;
        c_1[1u] = _e182.y;
        c_1[2u] = _e182.z;
    }
    let _e189 = c_1;
    return _e189;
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

    let _e201 = (*lower);
    lo_1 = _e201.xyz;
    let _e203 = (*upper);
    hi_1 = _e203.xyz;
    let _e205 = (*ray);
    let _e208 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e205)) / max(abs(_e208), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e212 = lo_1;
    let _e213 = (*eye);
    let _e215 = inv;
    a = ((_e212 - _e213) * _e215);
    let _e217 = hi_1;
    let _e218 = (*eye);
    let _e220 = inv;
    b = ((_e217 - _e218) * _e220);
    let _e222 = a;
    let _e223 = b;
    nearT = min(_e222, _e223);
    let _e225 = a;
    let _e226 = b;
    farT = max(_e225, _e226);
    let _e229 = nearT[0u];
    let _e231 = nearT[1u];
    let _e233 = nearT[2u];
    enter = max(0f, max(_e229, max(_e231, _e233)));
    let _e238 = farT[0u];
    let _e240 = farT[1u];
    let _e242 = farT[2u];
    leave = min(1f, min(_e238, min(_e240, _e242)));
    let _e246 = leave;
    let _e247 = enter;
    if (_e246 <= _e247) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e250 = (*lower)[3u];
    let _e252 = scale;
    p = floor((vec4(_e250) / _e252));
    let _e256 = (*upper)[3u];
    let _e258 = scale;
    q = floor((vec4(_e256) / _e258));
    let _e261 = p;
    let _e262 = p;
    p = ((_e261 - (floor((_e262 / vec4(64f))) * 64f)) / vec4(63f));
    let _e270 = q;
    let _e271 = q;
    q = ((_e270 - (floor((_e271 / vec4(64f))) * 64f)) / vec4(63f));
    let _e279 = hi_1;
    let _e280 = lo_1;
    extent = ((_e279 - _e280) + vec3<f32>(0f, 0f, 128f));
    let _e283 = lo_1;
    let _e284 = p;
    let _e286 = extent;
    lightA = (_e283 + (_e284.xyz * _e286));
    let _e289 = lo_1;
    let _e290 = q;
    let _e292 = extent;
    lightB = (_e289 + (_e290.xyz * _e292));
    let _e296 = hi_1[2u];
    let _e298 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e296 - _e298) * 0.4f)));
    let _e303 = (*ray);
    distanceToSurface = max(length(_e303), 0.0001f);
    let _e306 = (*ray);
    let _e307 = distanceToSurface;
    direction = (_e306 / vec3(_e307));
    let _e310 = leave;
    let _e311 = enter;
    strideT = ((_e310 - _e311) * 0.25f);
    let _e314 = distanceToSurface;
    let _e315 = strideT;
    let _e317 = (*extinction);
    stepStops = ((_e314 * _e315) * _e317);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e319 = lo_1;
    let _e320 = (*lamp);
    let _e323 = (*lamp)[3u];
    gridLo = max(_e319, (_e320.xyz - vec3(_e323)));
    let _e327 = hi_1;
    let _e328 = (*lamp);
    let _e331 = (*lamp)[3u];
    gridHi = min(_e327, (_e328.xyz + vec3(_e331)));
    let _e335 = gridHi;
    let _e336 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e335 - _e336), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e340 = i;
        if (_e340 < 4i) {
            let _e342 = (*eye);
            let _e343 = (*ray);
            let _e344 = enter;
            let _e345 = i;
            let _e348 = strideT;
            pos = (_e342 + (_e343 * (_e344 + ((f32(_e345) + 0.5f) * _e348))));
            let _e354 = hi_1[2u];
            let _e356 = pos[2u];
            height = max((_e354 - _e356), 0f);
            let _e359 = pos;
            fold = sin(dot(_e359, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e362 = fold;
            let _e363 = pos;
            let _e365 = fold;
            strata = (_e362 * sin((dot(_e363, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e365)));
            let _e369 = height;
            let _e370 = strata;
            layer = max(0f, (_e369 * (1f + (0.32f * _e370))));
            let _e375 = edge;
            let _e376 = layer;
            let _e378 = height;
            let _e384 = strata;
            density = ((smoothstep(0f, _e375, _e376) * (0.78f + (0.42f * min((_e378 / 64f), 1f)))) * (1f + (0.22f * _e384)));
            let _e388 = transmission;
            let _e389 = stepStops;
            let _e391 = density;
            nextT = (_e388 * exp2((-(_e389) * _e391)));
            let _e395 = lightA;
            let _e396 = pos;
            da = (_e395 - _e396);
            let _e398 = lightB;
            let _e399 = pos;
            db = (_e398 - _e399);
            let _e401 = da;
            let _e402 = da;
            fallA = (16384f / (16384f + dot(_e401, _e402)));
            let _e406 = db;
            let _e407 = db;
            fallB = (16384f / (16384f + dot(_e406, _e407)));
            let _e412 = p[3u];
            let _e413 = fallA;
            let _e415 = direction;
            let _e416 = da;
            let _e419 = fallA;
            let _e426 = q[3u];
            let _e427 = fallB;
            let _e429 = direction;
            let _e430 = db;
            let _e433 = fallB;
            direct = (((_e412 * _e413) * (1f + (((0.65f * dot(_e415, _e416)) * sqrt(_e419)) / 128f))) + ((_e426 * _e427) * (1f + (((0.65f * dot(_e429, _e430)) * sqrt(_e433)) / 128f))));
            let _e441 = p[3u];
            let _e443 = q[3u];
            let _e447 = direct;
            source = ((1f - (0.12f * max(_e441, _e443))) + (1.1f * _e447));
            let _e450 = transmission;
            let _e451 = nextT;
            let _e453 = source;
            let _e455 = scatter;
            scatter = (_e455 + ((_e450 - _e451) * _e453));
            let _e457 = (*lamp);
            let _e459 = pos;
            toLamp = (_e457.xyz - _e459);
            let _e461 = toLamp;
            let _e462 = toLamp;
            d2_ = dot(_e461, _e462);
            let _e465 = (*lamp)[3u];
            let _e466 = (_e465 > 0f);
            phi_715_ = _e466;
            if _e466 {
                let _e467 = d2_;
                let _e469 = (*lamp)[3u];
                let _e471 = (*lamp)[3u];
                phi_715_ = (_e467 < (_e469 * _e471));
            }
            let _e475 = phi_715_;
            if _e475 {
                let _e476 = pos;
                let _e477 = gridLo;
                let _e479 = gridScale;
                uv_1 = clamp((((_e476 - _e477) * _e479) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e483 = uv_1;
                cell = min(floor(_e483), vec3<f32>(6f, 6f, 1f));
                let _e486 = uv_1;
                let _e487 = cell;
                w = (_e486 - _e487);
                let _e490 = cell[0u];
                x = i32(_e490);
                let _e492 = x;
                if (_e492 < 4i) {
                    let _e494 = x;
                    let _e497 = (*maskA)[(_e494 & 3i)];
                    local = _e497;
                } else {
                    let _e498 = x;
                    let _e501 = (*maskB)[(_e498 & 3i)];
                    local = _e501;
                }
                let _e502 = local;
                a0_ = _e502;
                let _e503 = x;
                if (_e503 < 3i) {
                    let _e505 = x;
                    let _e509 = (*maskA)[((_e505 + 1i) & 3i)];
                    local_1 = _e509;
                } else {
                    let _e510 = x;
                    let _e514 = (*maskB)[((_e510 + 1i) & 3i)];
                    local_1 = _e514;
                }
                let _e515 = local_1;
                a1_ = _e515;
                let _e516 = a0_;
                let _e517 = a1_;
                let _e518 = a0_;
                let _e519 = a1_;
                let _e522 = cell[1u];
                let _e525 = cell[2u];
                packedBits = ((vec4<f32>(_e516, _e517, _e518, _e519) * exp2((-(_e522) - (8f * _e525)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e531 = packedBits;
                bits = floor(_e531);
                let _e533 = bits;
                shifted = floor((_e533 * 0.5f));
                let _e536 = bits;
                let _e537 = shifted;
                let _e540 = shifted;
                let _e541 = shifted;
                let _e547 = w[1u];
                vis = mix((_e536 - (_e537 * 2f)), (_e540 - (floor((_e541 * 0.5f)) * 2f)), vec4(_e547));
                let _e550 = vis;
                let _e552 = vis;
                let _e555 = w[0u];
                slices = mix(_e550.xz, _e552.yw, vec2(_e555));
                let _e559 = slices[0u];
                let _e561 = slices[1u];
                let _e563 = w[2u];
                visibility = mix(_e559, _e561, _e563);
                let _e565 = d2_;
                let _e567 = (*lamp)[3u];
                let _e569 = (*lamp)[3u];
                radial = (1f - (_e565 / (_e567 * _e569)));
                let _e573 = direction;
                let _e574 = toLamp;
                let _e576 = d2_;
                mu = (dot(_e573, _e574) / sqrt((_e576 + 64f)));
                let _e580 = mu;
                denom = (1.2025f - (0.9f * _e580));
                let _e583 = denom;
                let _e584 = denom;
                phase = (0.7975f / (_e583 * sqrt(_e584)));
                let _e588 = transmission;
                let _e589 = nextT;
                let _e591 = visibility;
                let _e593 = radial;
                let _e595 = radial;
                let _e597 = phase;
                let _e599 = shaft;
                shaft = (_e599 + (((((_e588 - _e589) * _e591) * _e593) * _e595) * _e597));
            }
            let _e601 = nextT;
            transmission = _e601;
            continue;
        } else {
            break;
        }
        continuing {
            let _e602 = i;
            i = (_e602 + 1i);
        }
    }
    let _e604 = transmission;
    let _e605 = scatter;
    let _e606 = shaft;
    return vec3<f32>(_e604, _e605, _e606);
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
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_13: f32;
    var param_14: f32;
    var param_15: vec4<f32>;
    var phi_1035_: bool;

    let _e159 = unnamed.fogEyeT[3u];
    if (_e159 > 0f) {
        let _e161 = fog_tex_coord_1;
        let _e163 = unnamed.fogEyeT;
        let _e167 = unnamed.fogEyeT;
        param_2 = _e167.xyz;
        param_3 = (_e161 - _e163.xyz);
        let _e170 = unnamed.fogDistanceVector;
        param_4 = _e170;
        let _e172 = unnamed.fogDepthVector;
        param_5 = _e172;
        let _e175 = unnamed.fogEyeT[3u];
        param_6 = _e175;
        let _e177 = unnamed.fogLamp;
        param_7 = _e177;
        let _e179 = unnamed.fogMaskA;
        param_8 = _e179;
        let _e181 = unnamed.fogMaskB;
        param_9 = _e181;
        let _e182 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e182;
        let _e184 = transfer[0u];
        opacity = (1f - _e184);
        let _e187 = unnamed.fogColor;
        let _e190 = transfer[1u];
        let _e193 = unnamed.fogRgb;
        let _e196 = transfer[2u];
        let _e199 = opacity;
        let _e202 = (((_e187.xyz * _e190) + (_e193.xyz * _e196)) / vec3(max(_e199, 0.000001f)));
        let _e203 = opacity;
        let _e206 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e202.x, _e202.y, _e202.z, (_e203 * _e206));
    } else {
        let _e215 = unnamed.packed_indices[0i][3u];
        let _e221 = unnamed.packed_indices[0i][3u];
        let _e226 = fog_tex_coord_1;
        let _e228 = textureSample(wired_bindless_images[(_e215 & 4095u)], wired_bindless_samplers[((_e221 >> bitcast<u32>(12i)) & 255u)], _e226.xy);
        let _e230 = unnamed.fogColor;
        fog = (_e228 * _e230);
    }
    param_10 = 0u;
    let _e232 = frag_tex_coord0_1;
    param_11 = _e232;
    param_12 = 0i;
    let _e233 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e233;
    let _e234 = sampledColor0_;
    let _e236 = unnamed.ent_color0_;
    color0_ = (_e234 * _e236);
    let _e238 = color0_;
    base = _e238;
    if override_type_6_3 {
        let _e240 = color0_[3u];
        if (_e240 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e243 = color0_[3u];
            if (_e243 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e246 = color0_[3u];
                if (_e246 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e248 = color0_;
    base = _e248;
    phi_1035_ = override_type_6_6;
    if override_type_6_6 {
        let _e250 = unnamed.worldLightParams;
        phi_1035_ = any((_e250.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e255 = phi_1035_;
    if _e255 {
        let _e258 = unnamed.worldLightParams[1u];
        wetness = clamp(_e258, 0f, 1f);
        let _e262 = unnamed.worldLightParams[2u];
        frost = clamp(_e262, 0f, 1f);
        let _e264 = base;
        luminance = dot(_e264.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e267 = wetness;
        let _e269 = base;
        let _e271 = (_e269.xyz * mix(1f, 0.82f, _e267));
        base[0u] = _e271.x;
        base[1u] = _e271.y;
        base[2u] = _e271.z;
        let _e278 = base;
        let _e280 = luminance;
        let _e282 = luminance;
        let _e284 = luminance;
        let _e286 = frost;
        let _e289 = mix(_e278.xyz, vec3<f32>((_e280 * 0.88f), (_e282 * 0.94f), _e284), vec3((_e286 * 0.55f)));
        base[0u] = _e289.x;
        base[1u] = _e289.y;
        base[2u] = _e289.z;
    }
    let _e298 = unnamed.materialFactors[0u];
    if (_e298 >= 0f) {
        let _e301 = unnamed.materialBaseColor;
        let _e302 = base;
        base = (_e302 * _e301);
    }
    let _e304 = color0_;
    let _e307 = unnamed.emissionRadiance;
    let _e310 = base;
    let _e312 = (_e310.xyz + (_e304.xyz * _e307.xyz));
    base[0u] = _e312.x;
    base[1u] = _e312.y;
    base[2u] = _e312.z;
    let _e319 = wired_advanced_fog_enabled_u0028_();
    if _e319 {
        let _e320 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e320;
        if override_type_6_7 {
            let _e321 = fogAmount;
            let _e323 = base;
            let _e325 = (_e323.xyz * (1f - _e321));
            base[0u] = _e325.x;
            base[1u] = _e325.y;
            base[2u] = _e325.z;
        } else {
            if override_type_6_8 {
                let _e332 = fogAmount;
                let _e334 = base;
                base = (_e334 * (1f - _e332));
            } else {
                if override_type_6_9 {
                    let _e336 = fogAmount;
                    let _e339 = base[3u];
                    base[3u] = (_e339 * (1f - _e336));
                } else {
                    let _e342 = base;
                    let _e345 = unnamed.advancedFogColorDensity;
                    let _e347 = fogAmount;
                    let _e349 = mix(_e342.xyz, _e345.xyz, vec3(_e347));
                    base[0u] = _e349.x;
                    base[1u] = _e349.y;
                    base[2u] = _e349.z;
                }
            }
        }
    } else {
        if override_type_6_10 {
            let _e356 = base;
            let _e359 = fog[3u];
            let _e361 = (_e356.xyz * (1f - _e359));
            base[0u] = _e361.x;
            base[1u] = _e361.y;
            base[2u] = _e361.z;
        } else {
            if override_type_6_11 {
                let _e368 = base;
                let _e370 = fog[3u];
                base = (_e368 * (1f - _e370));
            } else {
                if override_type_6_12 {
                    let _e374 = base[3u];
                    let _e376 = fog[3u];
                    base[3u] = (_e374 * (1f - _e376));
                } else {
                    let _e380 = base;
                    let _e381 = fog;
                    let _e383 = fog[3u];
                    base = mix(_e380, _e381, vec4(_e383));
                }
            }
        }
    }
    if override_type_6_13 {
        let _e387 = base[3u];
        if (_e387 == 0f) {
            discard;
        }
    } else {
        if override_type_6_14 {
            let _e389 = base;
            let _e391 = base;
            if (dot(_e389.xyz, _e391.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e395 = base;
    out_color = _e395;
    let _e397 = color0_[3u];
    param_13 = _e397;
    let _e398 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_13));
    param_14 = _e398;
    let _e399 = base;
    param_15 = _e399;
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
