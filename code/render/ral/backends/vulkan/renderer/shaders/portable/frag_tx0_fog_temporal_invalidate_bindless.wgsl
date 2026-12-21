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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e137 = (*sceneColor)[0u];
    let _e139 = (*sceneColor)[1u];
    let _e141 = (*sceneColor)[2u];
    let _e146 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e137, max(_e139, _e141)), 0f, 1f), 0f, 0f, clamp(_e146, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e139 = (*alpha);
        let _e142 = span;
        return clamp((abs((_e139 - alpha_test_value)) / _e142), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e145 = (*alpha);
            return clamp(((alpha_test_value - _e145) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e150 = (*alpha);
                return clamp(((_e150 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e137 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e137 + 0.5f));
    let _e142 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e144 = fogType;
    let _e147 = fogType;
    return (((_e142 > 0.5f) && (_e144 >= 1i)) && (_e147 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e137 = wired_advanced_fog_enabled_u0028_();
    if !(_e137) {
        return 0f;
    }
    let _e140 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e140, 0.000001f));
    let _e145 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e145 + 0.5f));
    let _e148 = fogType_1;
    if (_e148 == 1i) {
        let _e152 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e152 <= 0f) {
            return 0f;
        }
        let _e154 = viewDepth;
        let _e157 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e154 / _e157), 0f, 1f);
    }
    let _e162 = unnamed.advancedFogColorDensity[3u];
    let _e164 = viewDepth;
    opticalDepth = (max(_e162, 0f) * _e164);
    let _e166 = fogType_1;
    if (_e166 == 2i) {
        let _e168 = opticalDepth;
        return clamp((1f - exp(-(_e168))), 0f, 1f);
    }
    let _e173 = opticalDepth;
    let _e174 = opticalDepth;
    return clamp((1f - exp(-((_e173 * _e174)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e137 = (*rgb);
    let _e140 = unnamed.worldLightParams[0u];
    boosted = (_e137 * _e140);
    let _e143 = boosted[0u];
    let _e145 = boosted[1u];
    let _e147 = boosted[2u];
    peak = max(_e143, max(_e145, _e147));
    let _e150 = peak;
    if (_e150 > 1f) {
        let _e152 = peak;
        let _e153 = boosted;
        boosted = (_e153 / vec3(_e152));
    }
    let _e156 = boosted;
    return _e156;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e138 = (*c);
    (*c) = max(_e138, vec3<f32>(0f, 0f, 0f));
    let _e140 = (*c);
    cutoff = (_e140 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e142 = (*c);
    lo = (_e142 / vec3(12.92f));
    let _e145 = (*c);
    hi = pow(((_e145 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e150 = hi;
    let _e151 = lo;
    let _e152 = cutoff;
    return mix(_e150, _e151, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e152));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e140 = (*role);
    let _e142 = (*role);
    let _e147 = unnamed.packed_indices[(_e140 / 4u)][(_e142 % 4u)];
    let _e150 = (*role);
    let _e152 = (*role);
    let _e157 = unnamed.packed_indices[(_e150 / 4u)][(_e152 % 4u)];
    let _e162 = (*uv);
    let _e163 = textureSample(wired_bindless_images[(_e147 & 4095u)], wired_bindless_samplers[((_e157 >> bitcast<u32>(12i)) & 255u)], _e162);
    c_1 = _e163;
    let _e164 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e164))) == 0i) {
        let _e169 = c_1;
        param = _e169.xyz;
        let _e171 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e171.x;
        c_1[1u] = _e171.y;
        c_1[2u] = _e171.z;
    }
    let _e178 = (*slot);
    if (lightmap_slot == (_e178 + 1i)) {
        let _e181 = c_1;
        param_1 = _e181.xyz;
        let _e183 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e183.x;
        c_1[1u] = _e183.y;
        c_1[2u] = _e183.z;
    }
    let _e190 = c_1;
    return _e190;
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

    let _e202 = (*lower);
    lo_1 = _e202.xyz;
    let _e204 = (*upper);
    hi_1 = _e204.xyz;
    let _e206 = (*ray);
    let _e209 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e206)) / max(abs(_e209), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e213 = lo_1;
    let _e214 = (*eye);
    let _e216 = inv;
    a = ((_e213 - _e214) * _e216);
    let _e218 = hi_1;
    let _e219 = (*eye);
    let _e221 = inv;
    b = ((_e218 - _e219) * _e221);
    let _e223 = a;
    let _e224 = b;
    nearT = min(_e223, _e224);
    let _e226 = a;
    let _e227 = b;
    farT = max(_e226, _e227);
    let _e230 = nearT[0u];
    let _e232 = nearT[1u];
    let _e234 = nearT[2u];
    enter = max(0f, max(_e230, max(_e232, _e234)));
    let _e239 = farT[0u];
    let _e241 = farT[1u];
    let _e243 = farT[2u];
    leave = min(1f, min(_e239, min(_e241, _e243)));
    let _e247 = leave;
    let _e248 = enter;
    if (_e247 <= _e248) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e251 = (*lower)[3u];
    let _e253 = scale;
    p = floor((vec4(_e251) / _e253));
    let _e257 = (*upper)[3u];
    let _e259 = scale;
    q = floor((vec4(_e257) / _e259));
    let _e262 = p;
    let _e263 = p;
    p = ((_e262 - (floor((_e263 / vec4(64f))) * 64f)) / vec4(63f));
    let _e271 = q;
    let _e272 = q;
    q = ((_e271 - (floor((_e272 / vec4(64f))) * 64f)) / vec4(63f));
    let _e280 = hi_1;
    let _e281 = lo_1;
    extent = ((_e280 - _e281) + vec3<f32>(0f, 0f, 128f));
    let _e284 = lo_1;
    let _e285 = p;
    let _e287 = extent;
    lightA = (_e284 + (_e285.xyz * _e287));
    let _e290 = lo_1;
    let _e291 = q;
    let _e293 = extent;
    lightB = (_e290 + (_e291.xyz * _e293));
    let _e297 = hi_1[2u];
    let _e299 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e297 - _e299) * 0.4f)));
    let _e304 = (*ray);
    distanceToSurface = max(length(_e304), 0.0001f);
    let _e307 = (*ray);
    let _e308 = distanceToSurface;
    direction = (_e307 / vec3(_e308));
    let _e311 = leave;
    let _e312 = enter;
    strideT = ((_e311 - _e312) * 0.25f);
    let _e315 = distanceToSurface;
    let _e316 = strideT;
    let _e318 = (*extinction);
    stepStops = ((_e315 * _e316) * _e318);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e320 = lo_1;
    let _e321 = (*lamp);
    let _e324 = (*lamp)[3u];
    gridLo = max(_e320, (_e321.xyz - vec3(_e324)));
    let _e328 = hi_1;
    let _e329 = (*lamp);
    let _e332 = (*lamp)[3u];
    gridHi = min(_e328, (_e329.xyz + vec3(_e332)));
    let _e336 = gridHi;
    let _e337 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e336 - _e337), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e341 = i;
        if (_e341 < 4i) {
            let _e343 = (*eye);
            let _e344 = (*ray);
            let _e345 = enter;
            let _e346 = i;
            let _e349 = strideT;
            pos = (_e343 + (_e344 * (_e345 + ((f32(_e346) + 0.5f) * _e349))));
            let _e355 = hi_1[2u];
            let _e357 = pos[2u];
            height = max((_e355 - _e357), 0f);
            let _e360 = pos;
            fold = sin(dot(_e360, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e363 = fold;
            let _e364 = pos;
            let _e366 = fold;
            strata = (_e363 * sin((dot(_e364, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e366)));
            let _e370 = height;
            let _e371 = strata;
            layer = max(0f, (_e370 * (1f + (0.32f * _e371))));
            let _e376 = edge;
            let _e377 = layer;
            let _e379 = height;
            let _e385 = strata;
            density = ((smoothstep(0f, _e376, _e377) * (0.78f + (0.42f * min((_e379 / 64f), 1f)))) * (1f + (0.22f * _e385)));
            let _e389 = transmission;
            let _e390 = stepStops;
            let _e392 = density;
            nextT = (_e389 * exp2((-(_e390) * _e392)));
            let _e396 = lightA;
            let _e397 = pos;
            da = (_e396 - _e397);
            let _e399 = lightB;
            let _e400 = pos;
            db = (_e399 - _e400);
            let _e402 = da;
            let _e403 = da;
            fallA = (16384f / (16384f + dot(_e402, _e403)));
            let _e407 = db;
            let _e408 = db;
            fallB = (16384f / (16384f + dot(_e407, _e408)));
            let _e413 = p[3u];
            let _e414 = fallA;
            let _e416 = direction;
            let _e417 = da;
            let _e420 = fallA;
            let _e427 = q[3u];
            let _e428 = fallB;
            let _e430 = direction;
            let _e431 = db;
            let _e434 = fallB;
            direct = (((_e413 * _e414) * (1f + (((0.65f * dot(_e416, _e417)) * sqrt(_e420)) / 128f))) + ((_e427 * _e428) * (1f + (((0.65f * dot(_e430, _e431)) * sqrt(_e434)) / 128f))));
            let _e442 = p[3u];
            let _e444 = q[3u];
            let _e448 = direct;
            source = ((1f - (0.12f * max(_e442, _e444))) + (1.1f * _e448));
            let _e451 = transmission;
            let _e452 = nextT;
            let _e454 = source;
            let _e456 = scatter;
            scatter = (_e456 + ((_e451 - _e452) * _e454));
            let _e458 = (*lamp);
            let _e460 = pos;
            toLamp = (_e458.xyz - _e460);
            let _e462 = toLamp;
            let _e463 = toLamp;
            d2_ = dot(_e462, _e463);
            let _e466 = (*lamp)[3u];
            let _e467 = (_e466 > 0f);
            phi_715_ = _e467;
            if _e467 {
                let _e468 = d2_;
                let _e470 = (*lamp)[3u];
                let _e472 = (*lamp)[3u];
                phi_715_ = (_e468 < (_e470 * _e472));
            }
            let _e476 = phi_715_;
            if _e476 {
                let _e477 = pos;
                let _e478 = gridLo;
                let _e480 = gridScale;
                uv_1 = clamp((((_e477 - _e478) * _e480) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e484 = uv_1;
                cell = min(floor(_e484), vec3<f32>(6f, 6f, 1f));
                let _e487 = uv_1;
                let _e488 = cell;
                w = (_e487 - _e488);
                let _e491 = cell[0u];
                x = i32(_e491);
                let _e493 = x;
                if (_e493 < 4i) {
                    let _e495 = x;
                    let _e498 = (*maskA)[(_e495 & 3i)];
                    local = _e498;
                } else {
                    let _e499 = x;
                    let _e502 = (*maskB)[(_e499 & 3i)];
                    local = _e502;
                }
                let _e503 = local;
                a0_ = _e503;
                let _e504 = x;
                if (_e504 < 3i) {
                    let _e506 = x;
                    let _e510 = (*maskA)[((_e506 + 1i) & 3i)];
                    local_1 = _e510;
                } else {
                    let _e511 = x;
                    let _e515 = (*maskB)[((_e511 + 1i) & 3i)];
                    local_1 = _e515;
                }
                let _e516 = local_1;
                a1_ = _e516;
                let _e517 = a0_;
                let _e518 = a1_;
                let _e519 = a0_;
                let _e520 = a1_;
                let _e523 = cell[1u];
                let _e526 = cell[2u];
                packedBits = ((vec4<f32>(_e517, _e518, _e519, _e520) * exp2((-(_e523) - (8f * _e526)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e532 = packedBits;
                bits = floor(_e532);
                let _e534 = bits;
                shifted = floor((_e534 * 0.5f));
                let _e537 = bits;
                let _e538 = shifted;
                let _e541 = shifted;
                let _e542 = shifted;
                let _e548 = w[1u];
                vis = mix((_e537 - (_e538 * 2f)), (_e541 - (floor((_e542 * 0.5f)) * 2f)), vec4(_e548));
                let _e551 = vis;
                let _e553 = vis;
                let _e556 = w[0u];
                slices = mix(_e551.xz, _e553.yw, vec2(_e556));
                let _e560 = slices[0u];
                let _e562 = slices[1u];
                let _e564 = w[2u];
                visibility = mix(_e560, _e562, _e564);
                let _e566 = d2_;
                let _e568 = (*lamp)[3u];
                let _e570 = (*lamp)[3u];
                radial = (1f - (_e566 / (_e568 * _e570)));
                let _e574 = direction;
                let _e575 = toLamp;
                let _e577 = d2_;
                mu = (dot(_e574, _e575) / sqrt((_e577 + 64f)));
                let _e581 = mu;
                denom = (1.2025f - (0.9f * _e581));
                let _e584 = denom;
                let _e585 = denom;
                phase = (0.7975f / (_e584 * sqrt(_e585)));
                let _e589 = transmission;
                let _e590 = nextT;
                let _e592 = visibility;
                let _e594 = radial;
                let _e596 = radial;
                let _e598 = phase;
                let _e600 = shaft;
                shaft = (_e600 + (((((_e589 - _e590) * _e592) * _e594) * _e596) * _e598));
            }
            let _e602 = nextT;
            transmission = _e602;
            continue;
        } else {
            break;
        }
        continuing {
            let _e603 = i;
            i = (_e603 + 1i);
        }
    }
    let _e605 = transmission;
    let _e606 = scatter;
    let _e607 = shaft;
    return vec3<f32>(_e605, _e606, _e607);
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
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_14: f32;
    var param_15: f32;
    var param_16: vec4<f32>;
    var phi_1046_: bool;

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
    let _e235 = frag_color0In_1;
    param_10 = _e235.xyz;
    let _e237 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e239 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e237.x, _e237.y, _e237.z, _e239);
    param_11 = 0u;
    let _e244 = frag_tex_coord0_1;
    param_12 = _e244;
    param_13 = 0i;
    let _e245 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e245;
    let _e246 = sampledColor0_;
    let _e247 = frag_color0_;
    color0_ = (_e246 * _e247);
    let _e249 = color0_;
    base = _e249;
    if override_type_6_3 {
        let _e251 = color0_[3u];
        if (_e251 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e254 = color0_[3u];
            if (_e254 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e257 = color0_[3u];
                if (_e257 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e259 = color0_;
    base = _e259;
    phi_1046_ = override_type_6_6;
    if override_type_6_6 {
        let _e261 = unnamed.worldLightParams;
        phi_1046_ = any((_e261.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e266 = phi_1046_;
    if _e266 {
        let _e269 = unnamed.worldLightParams[1u];
        wetness = clamp(_e269, 0f, 1f);
        let _e273 = unnamed.worldLightParams[2u];
        frost = clamp(_e273, 0f, 1f);
        let _e275 = base;
        luminance = dot(_e275.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e278 = wetness;
        let _e280 = base;
        let _e282 = (_e280.xyz * mix(1f, 0.82f, _e278));
        base[0u] = _e282.x;
        base[1u] = _e282.y;
        base[2u] = _e282.z;
        let _e289 = base;
        let _e291 = luminance;
        let _e293 = luminance;
        let _e295 = luminance;
        let _e297 = frost;
        let _e300 = mix(_e289.xyz, vec3<f32>((_e291 * 0.88f), (_e293 * 0.94f), _e295), vec3((_e297 * 0.55f)));
        base[0u] = _e300.x;
        base[1u] = _e300.y;
        base[2u] = _e300.z;
    }
    let _e309 = unnamed.materialFactors[0u];
    if (_e309 >= 0f) {
        let _e312 = unnamed.materialBaseColor;
        let _e313 = base;
        base = (_e313 * _e312);
    }
    let _e315 = color0_;
    let _e318 = unnamed.emissionRadiance;
    let _e321 = base;
    let _e323 = (_e321.xyz + (_e315.xyz * _e318.xyz));
    base[0u] = _e323.x;
    base[1u] = _e323.y;
    base[2u] = _e323.z;
    let _e330 = wired_advanced_fog_enabled_u0028_();
    if _e330 {
        let _e331 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e331;
        if override_type_6_7 {
            let _e332 = fogAmount;
            let _e334 = base;
            let _e336 = (_e334.xyz * (1f - _e332));
            base[0u] = _e336.x;
            base[1u] = _e336.y;
            base[2u] = _e336.z;
        } else {
            if override_type_6_8 {
                let _e343 = fogAmount;
                let _e345 = base;
                base = (_e345 * (1f - _e343));
            } else {
                if override_type_6_9 {
                    let _e347 = fogAmount;
                    let _e350 = base[3u];
                    base[3u] = (_e350 * (1f - _e347));
                } else {
                    let _e353 = base;
                    let _e356 = unnamed.advancedFogColorDensity;
                    let _e358 = fogAmount;
                    let _e360 = mix(_e353.xyz, _e356.xyz, vec3(_e358));
                    base[0u] = _e360.x;
                    base[1u] = _e360.y;
                    base[2u] = _e360.z;
                }
            }
        }
    } else {
        if override_type_6_10 {
            let _e367 = base;
            let _e370 = fog[3u];
            let _e372 = (_e367.xyz * (1f - _e370));
            base[0u] = _e372.x;
            base[1u] = _e372.y;
            base[2u] = _e372.z;
        } else {
            if override_type_6_11 {
                let _e379 = base;
                let _e381 = fog[3u];
                base = (_e379 * (1f - _e381));
            } else {
                if override_type_6_12 {
                    let _e385 = base[3u];
                    let _e387 = fog[3u];
                    base[3u] = (_e385 * (1f - _e387));
                } else {
                    let _e391 = base;
                    let _e392 = fog;
                    let _e394 = fog[3u];
                    base = mix(_e391, _e392, vec4(_e394));
                }
            }
        }
    }
    if override_type_6_13 {
        let _e398 = base[3u];
        if (_e398 == 0f) {
            discard;
        }
    } else {
        if override_type_6_14 {
            let _e400 = base;
            let _e402 = base;
            if (dot(_e400.xyz, _e402.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e406 = base;
    out_color = _e406;
    let _e408 = color0_[3u];
    param_14 = _e408;
    let _e409 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_14));
    param_15 = _e409;
    let _e410 = base;
    param_16 = _e410;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_15), (&param_16));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
