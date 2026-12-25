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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_: bool = (tex_mode == 1i);
override override_type_3_1: bool = (tex_mode == 2i);
override override_type_3_2: bool = (lightmap_slot != 0i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot == 1i);
override override_type_3_5: bool = (lightmap_slot == 2i);
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e145 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e145 + 0.5f));
    let _e150 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e152 = fogType;
    let _e155 = fogType;
    return (((_e150 > 0.5f) && (_e152 >= 1i)) && (_e155 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e145 = wired_advanced_fog_enabled_u0028_();
    if !(_e145) {
        return 0f;
    }
    let _e148 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e148, 0.000001f));
    let _e153 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e153 + 0.5f));
    let _e156 = fogType_1;
    if (_e156 == 1i) {
        let _e160 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e160 <= 0f) {
            return 0f;
        }
        let _e162 = viewDepth;
        let _e165 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e162 / _e165), 0f, 1f);
    }
    let _e170 = unnamed.advancedFogColorDensity[3u];
    let _e172 = viewDepth;
    opticalDepth = (max(_e170, 0f) * _e172);
    let _e174 = fogType_1;
    if (_e174 == 2i) {
        let _e176 = opticalDepth;
        return clamp((1f - exp(-(_e176))), 0f, 1f);
    }
    let _e181 = opticalDepth;
    let _e182 = opticalDepth;
    return clamp((1f - exp(-((_e181 * _e182)))), 0f, 1f);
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

    let _e155 = (*hist)[1u];
    let _e156 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e155 * _e156) - 1f))));
    let _e163 = (*hist)[0u];
    raw = clamp(_e163, 0f, 1f);
    let _e165 = raw;
    let _e166 = raw;
    let _e170 = confidence;
    v = mix(1f, (_e165 * (0.35f + (0.65f * _e166))), _e170);
    let _e172 = (*tint);
    c = clamp(_e172, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e174 = c;
    let _e177 = v;
    let _e179 = c;
    let _e183 = v;
    let _e185 = c;
    let _e189 = v;
    bounce = (((((((((_e174 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e177) - (_e179 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e183) + (_e185 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e189);
    let _e191 = (*baked);
    light = dot(_e191, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e193 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e193)));
    let _e197 = weight;
    let _e199 = v;
    let _e201 = v;
    gain = (1f - (((0.72f * _e197) * _e199) * (1f - _e201)));
    let _e205 = gain;
    let _e206 = bounce;
    let _e207 = v;
    let _e210 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e206, vec3(_e207), vec3<f32>(1f, 1f, 1f)), vec3(_e210)) * _e205);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e145 = (*rgb);
    let _e148 = unnamed.worldLightParams[0u];
    boosted = (_e145 * _e148);
    let _e151 = boosted[0u];
    let _e153 = boosted[1u];
    let _e155 = boosted[2u];
    peak = max(_e151, max(_e153, _e155));
    let _e158 = peak;
    if (_e158 > 1f) {
        let _e160 = peak;
        let _e161 = boosted;
        boosted = (_e161 / vec3(_e160));
    }
    let _e164 = boosted;
    return _e164;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e146 = (*c_1);
    (*c_1) = max(_e146, vec3<f32>(0f, 0f, 0f));
    let _e148 = (*c_1);
    cutoff = (_e148 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e150 = (*c_1);
    lo = (_e150 / vec3(12.92f));
    let _e153 = (*c_1);
    hi = pow(((_e153 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e158 = hi;
    let _e159 = lo;
    let _e160 = cutoff;
    return mix(_e158, _e159, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e160));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e148 = (*role);
    let _e150 = (*role);
    let _e155 = unnamed.packed_indices[(_e148 / 4u)][(_e150 % 4u)];
    let _e158 = (*role);
    let _e160 = (*role);
    let _e165 = unnamed.packed_indices[(_e158 / 4u)][(_e160 % 4u)];
    let _e170 = (*uv);
    let _e171 = textureSample(wired_bindless_images[(_e155 & 4095u)], wired_bindless_samplers[((_e165 >> bitcast<u32>(12i)) & 255u)], _e170);
    c_2 = _e171;
    let _e172 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e172))) == 0i) {
        let _e177 = c_2;
        param = _e177.xyz;
        let _e179 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e179.x;
        c_2[1u] = _e179.y;
        c_2[2u] = _e179.z;
    }
    let _e186 = (*slot);
    if (lightmap_slot == (_e186 + 1i)) {
        let _e189 = c_2;
        param_1 = _e189.xyz;
        let _e191 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e191.x;
        c_2[1u] = _e191.y;
        c_2[2u] = _e191.z;
    }
    let _e198 = c_2;
    return _e198;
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
    var phi_655_: bool;

    let _e210 = (*lower);
    lo_1 = _e210.xyz;
    let _e212 = (*upper);
    hi_1 = _e212.xyz;
    let _e214 = (*ray);
    let _e217 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e214)) / max(abs(_e217), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e221 = lo_1;
    let _e222 = (*eye);
    let _e224 = inv;
    a = ((_e221 - _e222) * _e224);
    let _e226 = hi_1;
    let _e227 = (*eye);
    let _e229 = inv;
    b = ((_e226 - _e227) * _e229);
    let _e231 = a;
    let _e232 = b;
    nearT = min(_e231, _e232);
    let _e234 = a;
    let _e235 = b;
    farT = max(_e234, _e235);
    let _e238 = nearT[0u];
    let _e240 = nearT[1u];
    let _e242 = nearT[2u];
    enter = max(0f, max(_e238, max(_e240, _e242)));
    let _e247 = farT[0u];
    let _e249 = farT[1u];
    let _e251 = farT[2u];
    leave = min(1f, min(_e247, min(_e249, _e251)));
    let _e255 = leave;
    let _e256 = enter;
    if (_e255 <= _e256) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e259 = (*lower)[3u];
    let _e261 = scale;
    p = floor((vec4(_e259) / _e261));
    let _e265 = (*upper)[3u];
    let _e267 = scale;
    q = floor((vec4(_e265) / _e267));
    let _e270 = p;
    let _e271 = p;
    p = ((_e270 - (floor((_e271 / vec4(64f))) * 64f)) / vec4(63f));
    let _e279 = q;
    let _e280 = q;
    q = ((_e279 - (floor((_e280 / vec4(64f))) * 64f)) / vec4(63f));
    let _e288 = hi_1;
    let _e289 = lo_1;
    extent = ((_e288 - _e289) + vec3<f32>(0f, 0f, 128f));
    let _e292 = lo_1;
    let _e293 = p;
    let _e295 = extent;
    lightA = (_e292 + (_e293.xyz * _e295));
    let _e298 = lo_1;
    let _e299 = q;
    let _e301 = extent;
    lightB = (_e298 + (_e299.xyz * _e301));
    let _e305 = hi_1[2u];
    let _e307 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e305 - _e307) * 0.4f)));
    let _e312 = (*ray);
    distanceToSurface = max(length(_e312), 0.0001f);
    let _e315 = (*ray);
    let _e316 = distanceToSurface;
    direction = (_e315 / vec3(_e316));
    let _e319 = leave;
    let _e320 = enter;
    strideT = ((_e319 - _e320) * 0.25f);
    let _e323 = distanceToSurface;
    let _e324 = strideT;
    let _e326 = (*extinction);
    stepStops = ((_e323 * _e324) * _e326);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e328 = lo_1;
    let _e329 = (*lamp);
    let _e332 = (*lamp)[3u];
    gridLo = max(_e328, (_e329.xyz - vec3(_e332)));
    let _e336 = hi_1;
    let _e337 = (*lamp);
    let _e340 = (*lamp)[3u];
    gridHi = min(_e336, (_e337.xyz + vec3(_e340)));
    let _e344 = gridHi;
    let _e345 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e344 - _e345), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e349 = i;
        if (_e349 < 4i) {
            let _e351 = (*eye);
            let _e352 = (*ray);
            let _e353 = enter;
            let _e354 = i;
            let _e357 = strideT;
            pos = (_e351 + (_e352 * (_e353 + ((f32(_e354) + 0.5f) * _e357))));
            let _e363 = hi_1[2u];
            let _e365 = pos[2u];
            height = max((_e363 - _e365), 0f);
            let _e368 = pos;
            fold = sin(dot(_e368, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e371 = fold;
            let _e372 = pos;
            let _e374 = fold;
            strata = (_e371 * sin((dot(_e372, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e374)));
            let _e378 = height;
            let _e379 = strata;
            layer = max(0f, (_e378 * (1f + (0.32f * _e379))));
            let _e384 = edge;
            let _e385 = layer;
            let _e387 = height;
            let _e393 = strata;
            density = ((smoothstep(0f, _e384, _e385) * (0.78f + (0.42f * min((_e387 / 64f), 1f)))) * (1f + (0.22f * _e393)));
            let _e397 = transmission;
            let _e398 = stepStops;
            let _e400 = density;
            nextT = (_e397 * exp2((-(_e398) * _e400)));
            let _e404 = lightA;
            let _e405 = pos;
            da = (_e404 - _e405);
            let _e407 = lightB;
            let _e408 = pos;
            db = (_e407 - _e408);
            let _e410 = da;
            let _e411 = da;
            fallA = (16384f / (16384f + dot(_e410, _e411)));
            let _e415 = db;
            let _e416 = db;
            fallB = (16384f / (16384f + dot(_e415, _e416)));
            let _e421 = p[3u];
            let _e422 = fallA;
            let _e424 = direction;
            let _e425 = da;
            let _e428 = fallA;
            let _e435 = q[3u];
            let _e436 = fallB;
            let _e438 = direction;
            let _e439 = db;
            let _e442 = fallB;
            direct = (((_e421 * _e422) * (1f + (((0.65f * dot(_e424, _e425)) * sqrt(_e428)) / 128f))) + ((_e435 * _e436) * (1f + (((0.65f * dot(_e438, _e439)) * sqrt(_e442)) / 128f))));
            let _e450 = p[3u];
            let _e452 = q[3u];
            let _e456 = direct;
            source = ((1f - (0.12f * max(_e450, _e452))) + (1.1f * _e456));
            let _e459 = transmission;
            let _e460 = nextT;
            let _e462 = source;
            let _e464 = scatter;
            scatter = (_e464 + ((_e459 - _e460) * _e462));
            let _e466 = (*lamp);
            let _e468 = pos;
            toLamp = (_e466.xyz - _e468);
            let _e470 = toLamp;
            let _e471 = toLamp;
            d2_ = dot(_e470, _e471);
            let _e474 = (*lamp)[3u];
            let _e475 = (_e474 > 0f);
            phi_655_ = _e475;
            if _e475 {
                let _e476 = d2_;
                let _e478 = (*lamp)[3u];
                let _e480 = (*lamp)[3u];
                phi_655_ = (_e476 < (_e478 * _e480));
            }
            let _e484 = phi_655_;
            if _e484 {
                let _e485 = pos;
                let _e486 = gridLo;
                let _e488 = gridScale;
                uv_1 = clamp((((_e485 - _e486) * _e488) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e492 = uv_1;
                cell = min(floor(_e492), vec3<f32>(6f, 6f, 1f));
                let _e495 = uv_1;
                let _e496 = cell;
                w = (_e495 - _e496);
                let _e499 = cell[0u];
                x = i32(_e499);
                let _e501 = x;
                if (_e501 < 4i) {
                    let _e503 = x;
                    let _e506 = (*maskA)[(_e503 & 3i)];
                    local = _e506;
                } else {
                    let _e507 = x;
                    let _e510 = (*maskB)[(_e507 & 3i)];
                    local = _e510;
                }
                let _e511 = local;
                a0_ = _e511;
                let _e512 = x;
                if (_e512 < 3i) {
                    let _e514 = x;
                    let _e518 = (*maskA)[((_e514 + 1i) & 3i)];
                    local_1 = _e518;
                } else {
                    let _e519 = x;
                    let _e523 = (*maskB)[((_e519 + 1i) & 3i)];
                    local_1 = _e523;
                }
                let _e524 = local_1;
                a1_ = _e524;
                let _e525 = a0_;
                let _e526 = a1_;
                let _e527 = a0_;
                let _e528 = a1_;
                let _e531 = cell[1u];
                let _e534 = cell[2u];
                packedBits = ((vec4<f32>(_e525, _e526, _e527, _e528) * exp2((-(_e531) - (8f * _e534)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e540 = packedBits;
                bits = floor(_e540);
                let _e542 = bits;
                shifted = floor((_e542 * 0.5f));
                let _e545 = bits;
                let _e546 = shifted;
                let _e549 = shifted;
                let _e550 = shifted;
                let _e556 = w[1u];
                vis = mix((_e545 - (_e546 * 2f)), (_e549 - (floor((_e550 * 0.5f)) * 2f)), vec4(_e556));
                let _e559 = vis;
                let _e561 = vis;
                let _e564 = w[0u];
                slices = mix(_e559.xz, _e561.yw, vec2(_e564));
                let _e568 = slices[0u];
                let _e570 = slices[1u];
                let _e572 = w[2u];
                visibility = mix(_e568, _e570, _e572);
                let _e574 = d2_;
                let _e576 = (*lamp)[3u];
                let _e578 = (*lamp)[3u];
                radial = (1f - (_e574 / (_e576 * _e578)));
                let _e582 = direction;
                let _e583 = toLamp;
                let _e585 = d2_;
                mu = (dot(_e582, _e583) / sqrt((_e585 + 64f)));
                let _e589 = mu;
                denom = (1.2025f - (0.9f * _e589));
                let _e592 = denom;
                let _e593 = denom;
                phase = (0.7975f / (_e592 * sqrt(_e593)));
                let _e597 = transmission;
                let _e598 = nextT;
                let _e600 = visibility;
                let _e602 = radial;
                let _e604 = radial;
                let _e606 = phase;
                let _e608 = shaft;
                shaft = (_e608 + (((((_e597 - _e598) * _e600) * _e602) * _e604) * _e606));
            }
            let _e610 = nextT;
            transmission = _e610;
            continue;
        } else {
            break;
        }
        continuing {
            let _e611 = i;
            i = (_e611 + 1i);
        }
    }
    let _e613 = transmission;
    let _e614 = scatter;
    let _e615 = shaft;
    return vec3<f32>(_e613, _e614, _e615);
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
    var sampledColor1_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec3<f32>;
    var param_19: vec2<f32>;
    var param_20: f32;
    var fogAmount: f32;
    var phi_1111_: bool;
    var phi_1186_: bool;

    let _e180 = unnamed.fogEyeT[3u];
    if (_e180 > 0f) {
        let _e182 = fog_tex_coord_1;
        let _e184 = unnamed.fogEyeT;
        let _e188 = unnamed.fogEyeT;
        param_2 = _e188.xyz;
        param_3 = (_e182 - _e184.xyz);
        let _e191 = unnamed.fogDistanceVector;
        param_4 = _e191;
        let _e193 = unnamed.fogDepthVector;
        param_5 = _e193;
        let _e196 = unnamed.fogEyeT[3u];
        param_6 = _e196;
        let _e198 = unnamed.fogLamp;
        param_7 = _e198;
        let _e200 = unnamed.fogMaskA;
        param_8 = _e200;
        let _e202 = unnamed.fogMaskB;
        param_9 = _e202;
        let _e203 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e203;
        let _e205 = transfer[0u];
        opacity = (1f - _e205);
        let _e208 = unnamed.fogColor;
        let _e211 = transfer[1u];
        let _e214 = unnamed.fogRgb;
        let _e217 = transfer[2u];
        let _e220 = opacity;
        let _e223 = (((_e208.xyz * _e211) + (_e214.xyz * _e217)) / vec3(max(_e220, 0.000001f)));
        let _e224 = opacity;
        let _e227 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e223.x, _e223.y, _e223.z, (_e224 * _e227));
    } else {
        let _e236 = unnamed.packed_indices[0i][3u];
        let _e242 = unnamed.packed_indices[0i][3u];
        let _e247 = fog_tex_coord_1;
        let _e249 = textureSample(wired_bindless_images[(_e236 & 4095u)], wired_bindless_samplers[((_e242 >> bitcast<u32>(12i)) & 255u)], _e247.xy);
        let _e251 = unnamed.fogColor;
        fog = (_e249 * _e251);
    }
    let _e253 = frag_color0In_1;
    param_10 = _e253.xyz;
    let _e255 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e257 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e255.x, _e255.y, _e255.z, _e257);
    param_11 = 0u;
    let _e262 = frag_tex_coord0_1;
    param_12 = _e262;
    param_13 = 0i;
    let _e263 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e263;
    param_14 = 1u;
    let _e264 = frag_tex_coord1_1;
    param_15 = _e264;
    param_16 = 1i;
    let _e265 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e265;
    let _e266 = sampledColor0_;
    let _e267 = frag_color0_;
    color0_ = (_e266 * _e267);
    if override_type_3_ {
        let _e269 = sampledColor1_;
        color1_ = _e269;
        let _e270 = color0_;
        let _e272 = color1_;
        let _e274 = (_e270.xyz + _e272.xyz);
        let _e276 = color0_[3u];
        let _e278 = color1_[3u];
        base = vec4<f32>(_e274.x, _e274.y, _e274.z, (_e276 * _e278));
    } else {
        if override_type_3_1 {
            let _e284 = sampledColor1_;
            let _e285 = frag_color0_;
            color1_1 = (_e284 * _e285);
            let _e287 = color0_;
            let _e289 = color1_1;
            let _e291 = (_e287.xyz + _e289.xyz);
            let _e293 = color0_[3u];
            let _e295 = color1_1[3u];
            base = vec4<f32>(_e291.x, _e291.y, _e291.z, (_e293 * _e295));
        } else {
            let _e301 = sampledColor1_;
            color1_2 = _e301;
            let _e302 = color0_;
            let _e304 = color1_2;
            let _e306 = (_e302.xyz * _e304.xyz);
            base[0u] = _e306.x;
            base[1u] = _e306.y;
            base[2u] = _e306.z;
            let _e314 = color0_[3u];
            let _e316 = color1_2[3u];
            base[3u] = (_e314 * _e316);
        }
    }
    phi_1111_ = override_type_3_2;
    if override_type_3_2 {
        let _e320 = unnamed.worldLightParams;
        phi_1111_ = any((_e320.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e325 = phi_1111_;
    if _e325 {
        let _e328 = unnamed.worldLightParams[1u];
        wetness = clamp(_e328, 0f, 1f);
        let _e332 = unnamed.worldLightParams[2u];
        frost = clamp(_e332, 0f, 1f);
        let _e334 = base;
        luminance = dot(_e334.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e337 = wetness;
        let _e339 = base;
        let _e341 = (_e339.xyz * mix(1f, 0.82f, _e337));
        base[0u] = _e341.x;
        base[1u] = _e341.y;
        base[2u] = _e341.z;
        let _e348 = base;
        let _e350 = luminance;
        let _e352 = luminance;
        let _e354 = luminance;
        let _e356 = frost;
        let _e359 = mix(_e348.xyz, vec3<f32>((_e350 * 0.88f), (_e352 * 0.94f), _e354), vec3((_e356 * 0.55f)));
        base[0u] = _e359.x;
        base[1u] = _e359.y;
        base[2u] = _e359.z;
    }
    let _e368 = unnamed.materialFactors[0u];
    if (_e368 >= 0f) {
        let _e371 = unnamed.materialBaseColor;
        let _e372 = base;
        base = (_e372 * _e371);
    }
    let _e377 = unnamed.packed_indices[2i][3u];
    let _e379 = ((_e377 != 0u) && override_type_3_3);
    phi_1186_ = _e379;
    if _e379 {
        let _e380 = textureDimensions(gtaoMap, 0i);
        phi_1186_ = (vec2<i32>(_e380).x > 8i);
    }
    let _e385 = phi_1186_;
    if _e385 {
        let _e386 = sampledColor0_;
        tint_1 = _e386.xyz;
        if override_type_3_4 {
            let _e388 = sampledColor1_;
            tint_1 = _e388.xyz;
        }
        let _e390 = sampledColor0_;
        baked_1 = _e390.xyz;
        if override_type_3_5 {
            let _e392 = sampledColor1_;
            baked_1 = _e392.xyz;
        }
        let _e394 = gl_FragCoord_1;
        let _e397 = textureLoad(gtaoMap, vec2<i32>(_e394.xy), 0i);
        let _e398 = tint_1;
        param_17 = _e398;
        let _e399 = baked_1;
        param_18 = _e399;
        param_19 = _e397.xy;
        let _e402 = gl_FragCoord_1[3u];
        param_20 = _e402;
        let _e403 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
        let _e404 = base;
        let _e406 = (_e404.xyz * _e403);
        base[0u] = _e406.x;
        base[1u] = _e406.y;
        base[2u] = _e406.z;
    }
    let _e413 = color0_;
    let _e416 = unnamed.emissionRadiance;
    let _e419 = base;
    let _e421 = (_e419.xyz + (_e413.xyz * _e416.xyz));
    base[0u] = _e421.x;
    base[1u] = _e421.y;
    base[2u] = _e421.z;
    let _e428 = wired_advanced_fog_enabled_u0028_();
    if _e428 {
        let _e429 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e429;
        if override_type_3_6 {
            let _e430 = fogAmount;
            let _e432 = base;
            let _e434 = (_e432.xyz * (1f - _e430));
            base[0u] = _e434.x;
            base[1u] = _e434.y;
            base[2u] = _e434.z;
        } else {
            if override_type_3_7 {
                let _e441 = fogAmount;
                let _e443 = base;
                base = (_e443 * (1f - _e441));
            } else {
                if override_type_3_8 {
                    let _e445 = fogAmount;
                    let _e448 = base[3u];
                    base[3u] = (_e448 * (1f - _e445));
                } else {
                    let _e451 = base;
                    let _e454 = unnamed.advancedFogColorDensity;
                    let _e456 = fogAmount;
                    let _e458 = mix(_e451.xyz, _e454.xyz, vec3(_e456));
                    base[0u] = _e458.x;
                    base[1u] = _e458.y;
                    base[2u] = _e458.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e465 = base;
            let _e468 = fog[3u];
            let _e470 = (_e465.xyz * (1f - _e468));
            base[0u] = _e470.x;
            base[1u] = _e470.y;
            base[2u] = _e470.z;
        } else {
            if override_type_3_10 {
                let _e477 = base;
                let _e479 = fog[3u];
                base = (_e477 * (1f - _e479));
            } else {
                if override_type_3_11 {
                    let _e483 = base[3u];
                    let _e485 = fog[3u];
                    base[3u] = (_e483 * (1f - _e485));
                } else {
                    let _e489 = base;
                    let _e490 = fog;
                    let _e492 = fog[3u];
                    base = mix(_e489, _e490, vec4(_e492));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e496 = base[3u];
        if (_e496 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e498 = base;
            let _e500 = base;
            if (dot(_e498.xyz, _e500.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e504 = base;
    out_color = _e504;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e11 = out_color;
    return _e11;
}
