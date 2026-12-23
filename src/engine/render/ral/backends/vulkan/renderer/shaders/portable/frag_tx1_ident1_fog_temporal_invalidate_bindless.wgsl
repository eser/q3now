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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_: bool = (tex_mode == 1i);
override override_type_6_1: bool = (tex_mode == 2i);
override override_type_6_2: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_3: bool = (acff == 1i);
override override_type_6_4: bool = (acff == 2i);
override override_type_6_5: bool = (acff == 3i);
override override_type_6_6: bool = (acff == 1i);
override override_type_6_7: bool = (acff == 2i);
override override_type_6_8: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_9: bool = (discard_mode == 1i);
override override_type_6_10: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e132 = (*sceneColor)[0u];
    let _e134 = (*sceneColor)[1u];
    let _e136 = (*sceneColor)[2u];
    let _e141 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e132, max(_e134, _e136)), 0f, 1f), 0f, 0f, clamp(_e141, 0f, 1f));
    return;
}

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
    var phi_672_: bool;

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
            phi_672_ = _e462;
            if _e462 {
                let _e463 = d2_;
                let _e465 = (*lamp)[3u];
                let _e467 = (*lamp)[3u];
                phi_672_ = (_e463 < (_e465 * _e467));
            }
            let _e471 = phi_672_;
            if _e471 {
                let _e472 = pos;
                let _e473 = gridLo;
                let _e475 = gridScale;
                uv_1 = clamp((((_e472 - _e473) * _e475) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e479 = uv_1;
                cell = min(floor(_e479), vec3<f32>(6f, 6f, 1f));
                let _e482 = uv_1;
                let _e483 = cell;
                w = (_e482 - _e483);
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
                let _e543 = w[1u];
                vis = mix((_e532 - (_e533 * 2f)), (_e536 - (floor((_e537 * 0.5f)) * 2f)), vec4(_e543));
                let _e546 = vis;
                let _e548 = vis;
                let _e551 = w[0u];
                slices = mix(_e546.xz, _e548.yw, vec2(_e551));
                let _e555 = slices[0u];
                let _e557 = slices[1u];
                let _e559 = w[2u];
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
    var sampledColor0_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var sampledColor1_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_16: f32;
    var param_17: vec4<f32>;
    var phi_1025_: bool;

    let _e161 = unnamed.fogEyeT[3u];
    if (_e161 > 0f) {
        let _e163 = fog_tex_coord_1;
        let _e165 = unnamed.fogEyeT;
        let _e169 = unnamed.fogEyeT;
        param_2 = _e169.xyz;
        param_3 = (_e163 - _e165.xyz);
        let _e172 = unnamed.fogDistanceVector;
        param_4 = _e172;
        let _e174 = unnamed.fogDepthVector;
        param_5 = _e174;
        let _e177 = unnamed.fogEyeT[3u];
        param_6 = _e177;
        let _e179 = unnamed.fogLamp;
        param_7 = _e179;
        let _e181 = unnamed.fogMaskA;
        param_8 = _e181;
        let _e183 = unnamed.fogMaskB;
        param_9 = _e183;
        let _e184 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e184;
        let _e186 = transfer[0u];
        opacity = (1f - _e186);
        let _e189 = unnamed.fogColor;
        let _e192 = transfer[1u];
        let _e195 = unnamed.fogRgb;
        let _e198 = transfer[2u];
        let _e201 = opacity;
        let _e204 = (((_e189.xyz * _e192) + (_e195.xyz * _e198)) / vec3(max(_e201, 0.000001f)));
        let _e205 = opacity;
        let _e208 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e204.x, _e204.y, _e204.z, (_e205 * _e208));
    } else {
        let _e217 = unnamed.packed_indices[0i][3u];
        let _e223 = unnamed.packed_indices[0i][3u];
        let _e228 = fog_tex_coord_1;
        let _e230 = textureSample(wired_bindless_images[(_e217 & 4095u)], wired_bindless_samplers[((_e223 >> bitcast<u32>(12i)) & 255u)], _e228.xy);
        let _e232 = unnamed.fogColor;
        fog = (_e230 * _e232);
    }
    param_10 = 0u;
    let _e234 = frag_tex_coord0_1;
    param_11 = _e234;
    param_12 = 0i;
    let _e235 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e235;
    param_13 = 1u;
    let _e236 = frag_tex_coord1_1;
    param_14 = _e236;
    param_15 = 1i;
    let _e237 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e237;
    let _e238 = sampledColor0_;
    color0_ = _e238;
    if override_type_6_ {
        let _e239 = sampledColor1_;
        color1_ = _e239;
        let _e240 = color0_;
        let _e242 = color1_;
        let _e244 = (_e240.xyz + _e242.xyz);
        let _e246 = color0_[3u];
        let _e248 = color1_[3u];
        base = vec4<f32>(_e244.x, _e244.y, _e244.z, (_e246 * _e248));
    } else {
        if override_type_6_1 {
            let _e254 = sampledColor1_;
            color1_1 = _e254;
            let _e255 = color0_;
            let _e257 = color1_1;
            let _e259 = (_e255.xyz + _e257.xyz);
            let _e261 = color0_[3u];
            let _e263 = color1_1[3u];
            base = vec4<f32>(_e259.x, _e259.y, _e259.z, (_e261 * _e263));
        } else {
            let _e269 = sampledColor1_;
            color1_2 = _e269;
            let _e270 = color0_;
            let _e272 = color1_2;
            let _e274 = (_e270.xyz * _e272.xyz);
            base[0u] = _e274.x;
            base[1u] = _e274.y;
            base[2u] = _e274.z;
            let _e282 = color0_[3u];
            let _e284 = color1_2[3u];
            base[3u] = (_e282 * _e284);
        }
    }
    phi_1025_ = override_type_6_2;
    if override_type_6_2 {
        let _e288 = unnamed.worldLightParams;
        phi_1025_ = any((_e288.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e293 = phi_1025_;
    if _e293 {
        let _e296 = unnamed.worldLightParams[1u];
        wetness = clamp(_e296, 0f, 1f);
        let _e300 = unnamed.worldLightParams[2u];
        frost = clamp(_e300, 0f, 1f);
        let _e302 = base;
        luminance = dot(_e302.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e305 = wetness;
        let _e307 = base;
        let _e309 = (_e307.xyz * mix(1f, 0.82f, _e305));
        base[0u] = _e309.x;
        base[1u] = _e309.y;
        base[2u] = _e309.z;
        let _e316 = base;
        let _e318 = luminance;
        let _e320 = luminance;
        let _e322 = luminance;
        let _e324 = frost;
        let _e327 = mix(_e316.xyz, vec3<f32>((_e318 * 0.88f), (_e320 * 0.94f), _e322), vec3((_e324 * 0.55f)));
        base[0u] = _e327.x;
        base[1u] = _e327.y;
        base[2u] = _e327.z;
    }
    let _e336 = unnamed.materialFactors[0u];
    if (_e336 >= 0f) {
        let _e339 = unnamed.materialBaseColor;
        let _e340 = base;
        base = (_e340 * _e339);
    }
    let _e342 = color0_;
    let _e345 = unnamed.emissionRadiance;
    let _e348 = base;
    let _e350 = (_e348.xyz + (_e342.xyz * _e345.xyz));
    base[0u] = _e350.x;
    base[1u] = _e350.y;
    base[2u] = _e350.z;
    let _e357 = wired_advanced_fog_enabled_u0028_();
    if _e357 {
        let _e358 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e358;
        if override_type_6_3 {
            let _e359 = fogAmount;
            let _e361 = base;
            let _e363 = (_e361.xyz * (1f - _e359));
            base[0u] = _e363.x;
            base[1u] = _e363.y;
            base[2u] = _e363.z;
        } else {
            if override_type_6_4 {
                let _e370 = fogAmount;
                let _e372 = base;
                base = (_e372 * (1f - _e370));
            } else {
                if override_type_6_5 {
                    let _e374 = fogAmount;
                    let _e377 = base[3u];
                    base[3u] = (_e377 * (1f - _e374));
                } else {
                    let _e380 = base;
                    let _e383 = unnamed.advancedFogColorDensity;
                    let _e385 = fogAmount;
                    let _e387 = mix(_e380.xyz, _e383.xyz, vec3(_e385));
                    base[0u] = _e387.x;
                    base[1u] = _e387.y;
                    base[2u] = _e387.z;
                }
            }
        }
    } else {
        if override_type_6_6 {
            let _e394 = base;
            let _e397 = fog[3u];
            let _e399 = (_e394.xyz * (1f - _e397));
            base[0u] = _e399.x;
            base[1u] = _e399.y;
            base[2u] = _e399.z;
        } else {
            if override_type_6_7 {
                let _e406 = base;
                let _e408 = fog[3u];
                base = (_e406 * (1f - _e408));
            } else {
                if override_type_6_8 {
                    let _e412 = base[3u];
                    let _e414 = fog[3u];
                    base[3u] = (_e412 * (1f - _e414));
                } else {
                    let _e418 = base;
                    let _e419 = fog;
                    let _e421 = fog[3u];
                    base = mix(_e418, _e419, vec4(_e421));
                }
            }
        }
    }
    if override_type_6_9 {
        let _e425 = base[3u];
        if (_e425 == 0f) {
            discard;
        }
    } else {
        if override_type_6_10 {
            let _e427 = base;
            let _e429 = base;
            if (dot(_e427.xyz, _e429.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e433 = base;
    out_color = _e433;
    param_16 = 1f;
    let _e434 = base;
    param_17 = _e434;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
