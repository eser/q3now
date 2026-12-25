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
override override_type_3_2: bool = (override_type_3_ || override_type_3_1);
override override_type_3_3: bool = (tex_mode == 3i);
override override_type_3_4: bool = (tex_mode == 4i);
override override_type_3_5: bool = (tex_mode == 5i);
override override_type_3_6: bool = (tex_mode == 6i);
override override_type_3_7: bool = (tex_mode == 7i);
override override_type_3_8: bool = (lightmap_slot != 0i);
override override_type_3_9: bool = (lightmap_slot != 0i);
override override_type_3_10: bool = (lightmap_slot == 1i);
override override_type_3_11: bool = (lightmap_slot == 2i);
override override_type_3_12: bool = (lightmap_slot == 3i);
@id(10) override acff: i32 = 0i;
override override_type_3_13: bool = (acff == 1i);
override override_type_3_14: bool = (acff == 2i);
override override_type_3_15: bool = (acff == 3i);
override override_type_3_16: bool = (acff == 1i);
override override_type_3_17: bool = (acff == 2i);
override override_type_3_18: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_19: bool = (discard_mode == 1i);
override override_type_3_20: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e155 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e155 + 0.5f));
    let _e160 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e162 = fogType;
    let _e165 = fogType;
    return (((_e160 > 0.5f) && (_e162 >= 1i)) && (_e165 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e155 = wired_advanced_fog_enabled_u0028_();
    if !(_e155) {
        return 0f;
    }
    let _e158 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e158, 0.000001f));
    let _e163 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e163 + 0.5f));
    let _e166 = fogType_1;
    if (_e166 == 1i) {
        let _e170 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e170 <= 0f) {
            return 0f;
        }
        let _e172 = viewDepth;
        let _e175 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e172 / _e175), 0f, 1f);
    }
    let _e180 = unnamed.advancedFogColorDensity[3u];
    let _e182 = viewDepth;
    opticalDepth = (max(_e180, 0f) * _e182);
    let _e184 = fogType_1;
    if (_e184 == 2i) {
        let _e186 = opticalDepth;
        return clamp((1f - exp(-(_e186))), 0f, 1f);
    }
    let _e191 = opticalDepth;
    let _e192 = opticalDepth;
    return clamp((1f - exp(-((_e191 * _e192)))), 0f, 1f);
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

    let _e165 = (*hist)[1u];
    let _e166 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e165 * _e166) - 1f))));
    let _e173 = (*hist)[0u];
    raw = clamp(_e173, 0f, 1f);
    let _e175 = raw;
    let _e176 = raw;
    let _e180 = confidence;
    v = mix(1f, (_e175 * (0.35f + (0.65f * _e176))), _e180);
    let _e182 = (*tint);
    c = clamp(_e182, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e184 = c;
    let _e187 = v;
    let _e189 = c;
    let _e193 = v;
    let _e195 = c;
    let _e199 = v;
    bounce = (((((((((_e184 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e187) - (_e189 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e193) + (_e195 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e199);
    let _e201 = (*baked);
    light = dot(_e201, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e203 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e203)));
    let _e207 = weight;
    let _e209 = v;
    let _e211 = v;
    gain = (1f - (((0.72f * _e207) * _e209) * (1f - _e211)));
    let _e215 = gain;
    let _e216 = bounce;
    let _e217 = v;
    let _e220 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e216, vec3(_e217), vec3<f32>(1f, 1f, 1f)), vec3(_e220)) * _e215);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e155 = (*rgb);
    let _e158 = unnamed.worldLightParams[0u];
    boosted = (_e155 * _e158);
    let _e161 = boosted[0u];
    let _e163 = boosted[1u];
    let _e165 = boosted[2u];
    peak = max(_e161, max(_e163, _e165));
    let _e168 = peak;
    if (_e168 > 1f) {
        let _e170 = peak;
        let _e171 = boosted;
        boosted = (_e171 / vec3(_e170));
    }
    let _e174 = boosted;
    return _e174;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e156 = (*c_1);
    (*c_1) = max(_e156, vec3<f32>(0f, 0f, 0f));
    let _e158 = (*c_1);
    cutoff = (_e158 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e160 = (*c_1);
    lo = (_e160 / vec3(12.92f));
    let _e163 = (*c_1);
    hi = pow(((_e163 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e168 = hi;
    let _e169 = lo;
    let _e170 = cutoff;
    return mix(_e168, _e169, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e170));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e158 = (*role);
    let _e160 = (*role);
    let _e165 = unnamed.packed_indices[(_e158 / 4u)][(_e160 % 4u)];
    let _e168 = (*role);
    let _e170 = (*role);
    let _e175 = unnamed.packed_indices[(_e168 / 4u)][(_e170 % 4u)];
    let _e180 = (*uv);
    let _e181 = textureSample(wired_bindless_images[(_e165 & 4095u)], wired_bindless_samplers[((_e175 >> bitcast<u32>(12i)) & 255u)], _e180);
    c_2 = _e181;
    let _e182 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e182))) == 0i) {
        let _e187 = c_2;
        param = _e187.xyz;
        let _e189 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e189.x;
        c_2[1u] = _e189.y;
        c_2[2u] = _e189.z;
    }
    let _e196 = (*slot);
    if (lightmap_slot == (_e196 + 1i)) {
        let _e199 = c_2;
        param_1 = _e199.xyz;
        let _e201 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e201.x;
        c_2[1u] = _e201.y;
        c_2[2u] = _e201.z;
    }
    let _e208 = c_2;
    return _e208;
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

    let _e220 = (*lower);
    lo_1 = _e220.xyz;
    let _e222 = (*upper);
    hi_1 = _e222.xyz;
    let _e224 = (*ray);
    let _e227 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e224)) / max(abs(_e227), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e231 = lo_1;
    let _e232 = (*eye);
    let _e234 = inv;
    a = ((_e231 - _e232) * _e234);
    let _e236 = hi_1;
    let _e237 = (*eye);
    let _e239 = inv;
    b = ((_e236 - _e237) * _e239);
    let _e241 = a;
    let _e242 = b;
    nearT = min(_e241, _e242);
    let _e244 = a;
    let _e245 = b;
    farT = max(_e244, _e245);
    let _e248 = nearT[0u];
    let _e250 = nearT[1u];
    let _e252 = nearT[2u];
    enter = max(0f, max(_e248, max(_e250, _e252)));
    let _e257 = farT[0u];
    let _e259 = farT[1u];
    let _e261 = farT[2u];
    leave = min(1f, min(_e257, min(_e259, _e261)));
    let _e265 = leave;
    let _e266 = enter;
    if (_e265 <= _e266) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e269 = (*lower)[3u];
    let _e271 = scale;
    p = floor((vec4(_e269) / _e271));
    let _e275 = (*upper)[3u];
    let _e277 = scale;
    q = floor((vec4(_e275) / _e277));
    let _e280 = p;
    let _e281 = p;
    p = ((_e280 - (floor((_e281 / vec4(64f))) * 64f)) / vec4(63f));
    let _e289 = q;
    let _e290 = q;
    q = ((_e289 - (floor((_e290 / vec4(64f))) * 64f)) / vec4(63f));
    let _e298 = hi_1;
    let _e299 = lo_1;
    extent = ((_e298 - _e299) + vec3<f32>(0f, 0f, 128f));
    let _e302 = lo_1;
    let _e303 = p;
    let _e305 = extent;
    lightA = (_e302 + (_e303.xyz * _e305));
    let _e308 = lo_1;
    let _e309 = q;
    let _e311 = extent;
    lightB = (_e308 + (_e309.xyz * _e311));
    let _e315 = hi_1[2u];
    let _e317 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e315 - _e317) * 0.4f)));
    let _e322 = (*ray);
    distanceToSurface = max(length(_e322), 0.0001f);
    let _e325 = (*ray);
    let _e326 = distanceToSurface;
    direction = (_e325 / vec3(_e326));
    let _e329 = leave;
    let _e330 = enter;
    strideT = ((_e329 - _e330) * 0.25f);
    let _e333 = distanceToSurface;
    let _e334 = strideT;
    let _e336 = (*extinction);
    stepStops = ((_e333 * _e334) * _e336);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e338 = lo_1;
    let _e339 = (*lamp);
    let _e342 = (*lamp)[3u];
    gridLo = max(_e338, (_e339.xyz - vec3(_e342)));
    let _e346 = hi_1;
    let _e347 = (*lamp);
    let _e350 = (*lamp)[3u];
    gridHi = min(_e346, (_e347.xyz + vec3(_e350)));
    let _e354 = gridHi;
    let _e355 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e354 - _e355), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e359 = i;
        if (_e359 < 4i) {
            let _e361 = (*eye);
            let _e362 = (*ray);
            let _e363 = enter;
            let _e364 = i;
            let _e367 = strideT;
            pos = (_e361 + (_e362 * (_e363 + ((f32(_e364) + 0.5f) * _e367))));
            let _e373 = hi_1[2u];
            let _e375 = pos[2u];
            height = max((_e373 - _e375), 0f);
            let _e378 = pos;
            fold = sin(dot(_e378, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e381 = fold;
            let _e382 = pos;
            let _e384 = fold;
            strata = (_e381 * sin((dot(_e382, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e384)));
            let _e388 = height;
            let _e389 = strata;
            layer = max(0f, (_e388 * (1f + (0.32f * _e389))));
            let _e394 = edge;
            let _e395 = layer;
            let _e397 = height;
            let _e403 = strata;
            density = ((smoothstep(0f, _e394, _e395) * (0.78f + (0.42f * min((_e397 / 64f), 1f)))) * (1f + (0.22f * _e403)));
            let _e407 = transmission;
            let _e408 = stepStops;
            let _e410 = density;
            nextT = (_e407 * exp2((-(_e408) * _e410)));
            let _e414 = lightA;
            let _e415 = pos;
            da = (_e414 - _e415);
            let _e417 = lightB;
            let _e418 = pos;
            db = (_e417 - _e418);
            let _e420 = da;
            let _e421 = da;
            fallA = (16384f / (16384f + dot(_e420, _e421)));
            let _e425 = db;
            let _e426 = db;
            fallB = (16384f / (16384f + dot(_e425, _e426)));
            let _e431 = p[3u];
            let _e432 = fallA;
            let _e434 = direction;
            let _e435 = da;
            let _e438 = fallA;
            let _e445 = q[3u];
            let _e446 = fallB;
            let _e448 = direction;
            let _e449 = db;
            let _e452 = fallB;
            direct = (((_e431 * _e432) * (1f + (((0.65f * dot(_e434, _e435)) * sqrt(_e438)) / 128f))) + ((_e445 * _e446) * (1f + (((0.65f * dot(_e448, _e449)) * sqrt(_e452)) / 128f))));
            let _e460 = p[3u];
            let _e462 = q[3u];
            let _e466 = direct;
            source = ((1f - (0.12f * max(_e460, _e462))) + (1.1f * _e466));
            let _e469 = transmission;
            let _e470 = nextT;
            let _e472 = source;
            let _e474 = scatter;
            scatter = (_e474 + ((_e469 - _e470) * _e472));
            let _e476 = (*lamp);
            let _e478 = pos;
            toLamp = (_e476.xyz - _e478);
            let _e480 = toLamp;
            let _e481 = toLamp;
            d2_ = dot(_e480, _e481);
            let _e484 = (*lamp)[3u];
            let _e485 = (_e484 > 0f);
            phi_655_ = _e485;
            if _e485 {
                let _e486 = d2_;
                let _e488 = (*lamp)[3u];
                let _e490 = (*lamp)[3u];
                phi_655_ = (_e486 < (_e488 * _e490));
            }
            let _e494 = phi_655_;
            if _e494 {
                let _e495 = pos;
                let _e496 = gridLo;
                let _e498 = gridScale;
                uv_1 = clamp((((_e495 - _e496) * _e498) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e502 = uv_1;
                cell = min(floor(_e502), vec3<f32>(6f, 6f, 1f));
                let _e505 = uv_1;
                let _e506 = cell;
                w = (_e505 - _e506);
                let _e509 = cell[0u];
                x = i32(_e509);
                let _e511 = x;
                if (_e511 < 4i) {
                    let _e513 = x;
                    let _e516 = (*maskA)[(_e513 & 3i)];
                    local = _e516;
                } else {
                    let _e517 = x;
                    let _e520 = (*maskB)[(_e517 & 3i)];
                    local = _e520;
                }
                let _e521 = local;
                a0_ = _e521;
                let _e522 = x;
                if (_e522 < 3i) {
                    let _e524 = x;
                    let _e528 = (*maskA)[((_e524 + 1i) & 3i)];
                    local_1 = _e528;
                } else {
                    let _e529 = x;
                    let _e533 = (*maskB)[((_e529 + 1i) & 3i)];
                    local_1 = _e533;
                }
                let _e534 = local_1;
                a1_ = _e534;
                let _e535 = a0_;
                let _e536 = a1_;
                let _e537 = a0_;
                let _e538 = a1_;
                let _e541 = cell[1u];
                let _e544 = cell[2u];
                packedBits = ((vec4<f32>(_e535, _e536, _e537, _e538) * exp2((-(_e541) - (8f * _e544)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e550 = packedBits;
                bits = floor(_e550);
                let _e552 = bits;
                shifted = floor((_e552 * 0.5f));
                let _e555 = bits;
                let _e556 = shifted;
                let _e559 = shifted;
                let _e560 = shifted;
                let _e566 = w[1u];
                vis = mix((_e555 - (_e556 * 2f)), (_e559 - (floor((_e560 * 0.5f)) * 2f)), vec4(_e566));
                let _e569 = vis;
                let _e571 = vis;
                let _e574 = w[0u];
                slices = mix(_e569.xz, _e571.yw, vec2(_e574));
                let _e578 = slices[0u];
                let _e580 = slices[1u];
                let _e582 = w[2u];
                visibility = mix(_e578, _e580, _e582);
                let _e584 = d2_;
                let _e586 = (*lamp)[3u];
                let _e588 = (*lamp)[3u];
                radial = (1f - (_e584 / (_e586 * _e588)));
                let _e592 = direction;
                let _e593 = toLamp;
                let _e595 = d2_;
                mu = (dot(_e592, _e593) / sqrt((_e595 + 64f)));
                let _e599 = mu;
                denom = (1.2025f - (0.9f * _e599));
                let _e602 = denom;
                let _e603 = denom;
                phase = (0.7975f / (_e602 * sqrt(_e603)));
                let _e607 = transmission;
                let _e608 = nextT;
                let _e610 = visibility;
                let _e612 = radial;
                let _e614 = radial;
                let _e616 = phase;
                let _e618 = shaft;
                shaft = (_e618 + (((((_e607 - _e608) * _e610) * _e612) * _e614) * _e616));
            }
            let _e620 = nextT;
            transmission = _e620;
            continue;
        } else {
            break;
        }
        continuing {
            let _e621 = i;
            i = (_e621 + 1i);
        }
    }
    let _e623 = transmission;
    let _e624 = scatter;
    let _e625 = shaft;
    return vec3<f32>(_e623, _e624, _e625);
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
    var frag_color1_: vec4<f32>;
    var param_11: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_12: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var sampledColor1_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor2_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: vec3<f32>;
    var param_24: vec2<f32>;
    var param_25: f32;
    var fogAmount: f32;
    var phi_1308_: bool;
    var phi_1383_: bool;

    let _e209 = unnamed.fogEyeT[3u];
    if (_e209 > 0f) {
        let _e211 = fog_tex_coord_1;
        let _e213 = unnamed.fogEyeT;
        let _e217 = unnamed.fogEyeT;
        param_2 = _e217.xyz;
        param_3 = (_e211 - _e213.xyz);
        let _e220 = unnamed.fogDistanceVector;
        param_4 = _e220;
        let _e222 = unnamed.fogDepthVector;
        param_5 = _e222;
        let _e225 = unnamed.fogEyeT[3u];
        param_6 = _e225;
        let _e227 = unnamed.fogLamp;
        param_7 = _e227;
        let _e229 = unnamed.fogMaskA;
        param_8 = _e229;
        let _e231 = unnamed.fogMaskB;
        param_9 = _e231;
        let _e232 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e232;
        let _e234 = transfer[0u];
        opacity = (1f - _e234);
        let _e237 = unnamed.fogColor;
        let _e240 = transfer[1u];
        let _e243 = unnamed.fogRgb;
        let _e246 = transfer[2u];
        let _e249 = opacity;
        let _e252 = (((_e237.xyz * _e240) + (_e243.xyz * _e246)) / vec3(max(_e249, 0.000001f)));
        let _e253 = opacity;
        let _e256 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e252.x, _e252.y, _e252.z, (_e253 * _e256));
    } else {
        let _e265 = unnamed.packed_indices[0i][3u];
        let _e271 = unnamed.packed_indices[0i][3u];
        let _e276 = fog_tex_coord_1;
        let _e278 = textureSample(wired_bindless_images[(_e265 & 4095u)], wired_bindless_samplers[((_e271 >> bitcast<u32>(12i)) & 255u)], _e276.xy);
        let _e280 = unnamed.fogColor;
        fog = (_e278 * _e280);
    }
    let _e282 = frag_color0In_1;
    param_10 = _e282.xyz;
    let _e284 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e286 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e284.x, _e284.y, _e284.z, _e286);
    let _e291 = frag_color1In_1;
    param_11 = _e291.xyz;
    let _e293 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e295 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e293.x, _e293.y, _e293.z, _e295);
    let _e300 = frag_color2In_1;
    param_12 = _e300.xyz;
    let _e302 = sRGBToLinear_u0028_vf3_u003b((&param_12));
    let _e304 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e302.x, _e302.y, _e302.z, _e304);
    param_13 = 0u;
    let _e309 = frag_tex_coord0_1;
    param_14 = _e309;
    param_15 = 0i;
    let _e310 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e310;
    param_16 = 1u;
    let _e311 = frag_tex_coord1_1;
    param_17 = _e311;
    param_18 = 1i;
    let _e312 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e312;
    param_19 = 2u;
    let _e313 = frag_tex_coord2_1;
    param_20 = _e313;
    param_21 = 2i;
    let _e314 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor2_ = _e314;
    let _e315 = sampledColor0_;
    let _e316 = frag_color0_;
    color0_ = (_e315 * _e316);
    if override_type_3_2 {
        let _e318 = sampledColor1_;
        let _e319 = frag_color1_;
        color1_ = (_e318 * _e319);
        let _e321 = sampledColor2_;
        let _e322 = frag_color2_;
        color2_ = (_e321 * _e322);
        let _e324 = color0_;
        let _e326 = color1_;
        let _e329 = color2_;
        let _e331 = ((_e324.xyz + _e326.xyz) + _e329.xyz);
        let _e333 = color0_[3u];
        let _e335 = color1_[3u];
        let _e338 = color2_[3u];
        base = vec4<f32>(_e331.x, _e331.y, _e331.z, ((_e333 * _e335) * _e338));
    } else {
        if override_type_3_3 {
            let _e344 = sampledColor1_;
            let _e345 = frag_color1_;
            color1_1 = (_e344 * _e345);
            let _e347 = sampledColor2_;
            let _e348 = frag_color2_;
            color2_1 = (_e347 * _e348);
            let _e351 = color0_[3u];
            let _e352 = color0_;
            color0_ = (_e352 * _e351);
            let _e355 = color1_1[3u];
            let _e356 = color1_1;
            color1_1 = (_e356 * _e355);
            let _e359 = color2_1[3u];
            let _e360 = color2_1;
            color2_1 = (_e360 * _e359);
            let _e362 = color0_;
            let _e364 = color1_1;
            let _e367 = color2_1;
            let _e369 = ((_e362.xyz + _e364.xyz) + _e367.xyz);
            let _e371 = color0_[3u];
            let _e373 = color1_1[3u];
            let _e376 = color2_1[3u];
            base = vec4<f32>(_e369.x, _e369.y, _e369.z, ((_e371 * _e373) * _e376));
        } else {
            if override_type_3_4 {
                let _e382 = sampledColor1_;
                let _e383 = frag_color1_;
                color1_2 = (_e382 * _e383);
                let _e385 = sampledColor2_;
                let _e386 = frag_color2_;
                color2_2 = (_e385 * _e386);
                let _e389 = color0_[3u];
                let _e391 = color0_;
                color0_ = (_e391 * (1f - _e389));
                let _e394 = color1_2[3u];
                let _e396 = color1_2;
                color1_2 = (_e396 * (1f - _e394));
                let _e399 = color2_2[3u];
                let _e401 = color2_2;
                color2_2 = (_e401 * (1f - _e399));
                let _e403 = color0_;
                let _e405 = color1_2;
                let _e408 = color2_2;
                let _e410 = ((_e403.xyz + _e405.xyz) + _e408.xyz);
                let _e412 = color0_[3u];
                let _e414 = color1_2[3u];
                let _e417 = color2_2[3u];
                base = vec4<f32>(_e410.x, _e410.y, _e410.z, ((_e412 * _e414) * _e417));
            } else {
                if override_type_3_5 {
                    let _e423 = sampledColor1_;
                    let _e424 = frag_color1_;
                    color1_3 = (_e423 * _e424);
                    let _e426 = sampledColor2_;
                    let _e427 = frag_color2_;
                    color2_3 = (_e426 * _e427);
                    let _e429 = color0_;
                    let _e430 = color1_3;
                    let _e432 = color1_3[3u];
                    let _e435 = color2_3;
                    let _e437 = color2_3[3u];
                    base = mix(mix(_e429, _e430, vec4(_e432)), _e435, vec4(_e437));
                } else {
                    if override_type_3_6 {
                        let _e440 = sampledColor1_;
                        let _e441 = frag_color1_;
                        color1_4 = (_e440 * _e441);
                        let _e443 = sampledColor2_;
                        let _e444 = frag_color2_;
                        color2_4 = (_e443 * _e444);
                        let _e446 = color2_4;
                        let _e447 = color1_4;
                        let _e448 = color0_;
                        let _e450 = color1_4[3u];
                        let _e454 = color2_4[3u];
                        base = mix(_e446, mix(_e447, _e448, vec4(_e450)), vec4(_e454));
                    } else {
                        if override_type_3_7 {
                            let _e457 = sampledColor1_;
                            let _e458 = frag_color1_;
                            color1_5 = (_e457 * _e458);
                            let _e460 = sampledColor2_;
                            let _e461 = frag_color2_;
                            color2_5 = (_e460 * _e461);
                            let _e463 = color2_5;
                            let _e465 = color2_5[3u];
                            let _e468 = color1_5;
                            let _e470 = color1_5[3u];
                            let _e474 = color0_;
                            base = (((_e463 + vec4(_e465)) * (_e468 + vec4(_e470))) * _e474);
                        } else {
                            let _e476 = sampledColor1_;
                            let _e477 = frag_color1_;
                            color1_6 = (_e476 * _e477);
                            let _e479 = sampledColor2_;
                            let _e480 = frag_color2_;
                            color2_6 = (_e479 * _e480);
                            let _e482 = color0_;
                            let _e484 = color1_6;
                            let _e487 = color2_6;
                            let _e489 = ((_e482.xyz * _e484.xyz) * _e487.xyz);
                            base[0u] = _e489.x;
                            base[1u] = _e489.y;
                            base[2u] = _e489.z;
                            let _e497 = color0_[3u];
                            let _e499 = color1_6[3u];
                            let _e502 = color2_6[3u];
                            base[3u] = ((_e497 * _e499) * _e502);
                        }
                    }
                }
            }
        }
    }
    phi_1308_ = override_type_3_8;
    if override_type_3_8 {
        let _e506 = unnamed.worldLightParams;
        phi_1308_ = any((_e506.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e511 = phi_1308_;
    if _e511 {
        let _e514 = unnamed.worldLightParams[1u];
        wetness = clamp(_e514, 0f, 1f);
        let _e518 = unnamed.worldLightParams[2u];
        frost = clamp(_e518, 0f, 1f);
        let _e520 = base;
        luminance = dot(_e520.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e523 = wetness;
        let _e525 = base;
        let _e527 = (_e525.xyz * mix(1f, 0.82f, _e523));
        base[0u] = _e527.x;
        base[1u] = _e527.y;
        base[2u] = _e527.z;
        let _e534 = base;
        let _e536 = luminance;
        let _e538 = luminance;
        let _e540 = luminance;
        let _e542 = frost;
        let _e545 = mix(_e534.xyz, vec3<f32>((_e536 * 0.88f), (_e538 * 0.94f), _e540), vec3((_e542 * 0.55f)));
        base[0u] = _e545.x;
        base[1u] = _e545.y;
        base[2u] = _e545.z;
    }
    let _e554 = unnamed.materialFactors[0u];
    if (_e554 >= 0f) {
        let _e557 = unnamed.materialBaseColor;
        let _e558 = base;
        base = (_e558 * _e557);
    }
    let _e563 = unnamed.packed_indices[2i][3u];
    let _e565 = ((_e563 != 0u) && override_type_3_9);
    phi_1383_ = _e565;
    if _e565 {
        let _e566 = textureDimensions(gtaoMap, 0i);
        phi_1383_ = (vec2<i32>(_e566).x > 8i);
    }
    let _e571 = phi_1383_;
    if _e571 {
        let _e572 = sampledColor0_;
        tint_1 = _e572.xyz;
        if override_type_3_10 {
            let _e574 = sampledColor1_;
            tint_1 = _e574.xyz;
        }
        let _e576 = sampledColor0_;
        baked_1 = _e576.xyz;
        if override_type_3_11 {
            let _e578 = sampledColor1_;
            baked_1 = _e578.xyz;
        }
        if override_type_3_12 {
            let _e580 = sampledColor2_;
            baked_1 = _e580.xyz;
        }
        let _e582 = gl_FragCoord_1;
        let _e585 = textureLoad(gtaoMap, vec2<i32>(_e582.xy), 0i);
        let _e586 = tint_1;
        param_22 = _e586;
        let _e587 = baked_1;
        param_23 = _e587;
        param_24 = _e585.xy;
        let _e590 = gl_FragCoord_1[3u];
        param_25 = _e590;
        let _e591 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_22), (&param_23), (&param_24), (&param_25));
        let _e592 = base;
        let _e594 = (_e592.xyz * _e591);
        base[0u] = _e594.x;
        base[1u] = _e594.y;
        base[2u] = _e594.z;
    }
    let _e601 = color0_;
    let _e604 = unnamed.emissionRadiance;
    let _e607 = base;
    let _e609 = (_e607.xyz + (_e601.xyz * _e604.xyz));
    base[0u] = _e609.x;
    base[1u] = _e609.y;
    base[2u] = _e609.z;
    let _e616 = wired_advanced_fog_enabled_u0028_();
    if _e616 {
        let _e617 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e617;
        if override_type_3_13 {
            let _e618 = fogAmount;
            let _e620 = base;
            let _e622 = (_e620.xyz * (1f - _e618));
            base[0u] = _e622.x;
            base[1u] = _e622.y;
            base[2u] = _e622.z;
        } else {
            if override_type_3_14 {
                let _e629 = fogAmount;
                let _e631 = base;
                base = (_e631 * (1f - _e629));
            } else {
                if override_type_3_15 {
                    let _e633 = fogAmount;
                    let _e636 = base[3u];
                    base[3u] = (_e636 * (1f - _e633));
                } else {
                    let _e639 = base;
                    let _e642 = unnamed.advancedFogColorDensity;
                    let _e644 = fogAmount;
                    let _e646 = mix(_e639.xyz, _e642.xyz, vec3(_e644));
                    base[0u] = _e646.x;
                    base[1u] = _e646.y;
                    base[2u] = _e646.z;
                }
            }
        }
    } else {
        if override_type_3_16 {
            let _e653 = base;
            let _e656 = fog[3u];
            let _e658 = (_e653.xyz * (1f - _e656));
            base[0u] = _e658.x;
            base[1u] = _e658.y;
            base[2u] = _e658.z;
        } else {
            if override_type_3_17 {
                let _e665 = base;
                let _e667 = fog[3u];
                base = (_e665 * (1f - _e667));
            } else {
                if override_type_3_18 {
                    let _e671 = base[3u];
                    let _e673 = fog[3u];
                    base[3u] = (_e671 * (1f - _e673));
                } else {
                    let _e677 = base;
                    let _e678 = fog;
                    let _e680 = fog[3u];
                    base = mix(_e677, _e678, vec4(_e680));
                }
            }
        }
    }
    if override_type_3_19 {
        let _e684 = base[3u];
        if (_e684 == 0f) {
            discard;
        }
    } else {
        if override_type_3_20 {
            let _e686 = base;
            let _e688 = base;
            if (dot(_e686.xyz, _e688.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e692 = base;
    out_color = _e692;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e17 = out_color;
    return _e17;
}
