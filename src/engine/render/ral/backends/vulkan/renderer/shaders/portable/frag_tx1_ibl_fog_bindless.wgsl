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
override override_type_3_: bool = (lightmap_slot == 1i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_1: bool = (tex_mode == 1i);
override override_type_3_2: bool = (tex_mode == 2i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot != 0i);
override override_type_3_5: bool = (lightmap_slot == 1i);
override override_type_3_6: bool = (lightmap_slot == 2i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_7: bool = (ibl_enabled != 0i);
override override_type_3_8: bool = (ibl_enabled == 1i);
@id(10) override acff: i32 = 0i;
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_15: bool = (discard_mode == 1i);
override override_type_3_16: bool = (discard_mode == 2i);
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
var<private> ibl_N_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> ibl_V_1: vec3<f32>;
@group(2) @binding(6)
var previousRadianceCube: texture_cube<f32>;
@group(2) @binding(38)
var previousRadianceCube_sampler: sampler;
@group(2) @binding(3)
var radianceCube: texture_cube<f32>;
@group(2) @binding(35)
var radianceCube_sampler: sampler;
@group(2) @binding(1)
var brdfLut: texture_2d<f32>;
@group(2) @binding(33)
var brdfLut_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e163 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e163 + 0.5f));
    let _e168 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e170 = fogType;
    let _e173 = fogType;
    return (((_e168 > 0.5f) && (_e170 >= 1i)) && (_e173 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e163 = wired_advanced_fog_enabled_u0028_();
    if !(_e163) {
        return 0f;
    }
    let _e166 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e166, 0.000001f));
    let _e171 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e171 + 0.5f));
    let _e174 = fogType_1;
    if (_e174 == 1i) {
        let _e178 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e178 <= 0f) {
            return 0f;
        }
        let _e180 = viewDepth;
        let _e183 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e180 / _e183), 0f, 1f);
    }
    let _e188 = unnamed.advancedFogColorDensity[3u];
    let _e190 = viewDepth;
    opticalDepth = (max(_e188, 0f) * _e190);
    let _e192 = fogType_1;
    if (_e192 == 2i) {
        let _e194 = opticalDepth;
        return clamp((1f - exp(-(_e194))), 0f, 1f);
    }
    let _e199 = opticalDepth;
    let _e200 = opticalDepth;
    return clamp((1f - exp(-((_e199 * _e200)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e166 = (*cosTheta);
    t = (1f - _e166);
    let _e168 = t;
    let _e169 = t;
    t2_ = (_e168 * _e169);
    let _e171 = (*roughness);
    let _e174 = (*F0_);
    Fmax = max(vec3((1f - _e171)), _e174);
    let _e176 = (*F0_);
    let _e177 = Fmax;
    let _e178 = (*F0_);
    let _e180 = t2_;
    let _e181 = t2_;
    let _e183 = t;
    return (_e176 + ((_e177 - _e178) * ((_e180 * _e181) * _e183)));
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

    let _e173 = (*hist)[1u];
    let _e174 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e173 * _e174) - 1f))));
    let _e181 = (*hist)[0u];
    raw = clamp(_e181, 0f, 1f);
    let _e183 = raw;
    let _e184 = raw;
    let _e188 = confidence;
    v = mix(1f, (_e183 * (0.35f + (0.65f * _e184))), _e188);
    let _e190 = (*tint);
    c = clamp(_e190, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e192 = c;
    let _e195 = v;
    let _e197 = c;
    let _e201 = v;
    let _e203 = c;
    let _e207 = v;
    bounce = (((((((((_e192 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e195) - (_e197 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e201) + (_e203 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e207);
    let _e209 = (*baked);
    light = dot(_e209, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e211 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e211)));
    let _e215 = weight;
    let _e217 = v;
    let _e219 = v;
    gain = (1f - (((0.72f * _e215) * _e217) * (1f - _e219)));
    let _e223 = gain;
    let _e224 = bounce;
    let _e225 = v;
    let _e228 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e224, vec3(_e225), vec3<f32>(1f, 1f, 1f)), vec3(_e228)) * _e223);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e163 = (*rgb);
    let _e166 = unnamed.worldLightParams[0u];
    boosted = (_e163 * _e166);
    let _e169 = boosted[0u];
    let _e171 = boosted[1u];
    let _e173 = boosted[2u];
    peak = max(_e169, max(_e171, _e173));
    let _e176 = peak;
    if (_e176 > 1f) {
        let _e178 = peak;
        let _e179 = boosted;
        boosted = (_e179 / vec3(_e178));
    }
    let _e182 = boosted;
    return _e182;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e164 = (*c_1);
    (*c_1) = max(_e164, vec3<f32>(0f, 0f, 0f));
    let _e166 = (*c_1);
    cutoff = (_e166 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e168 = (*c_1);
    lo = (_e168 / vec3(12.92f));
    let _e171 = (*c_1);
    hi = pow(((_e171 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e176 = hi;
    let _e177 = lo;
    let _e178 = cutoff;
    return mix(_e176, _e177, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e178));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e166 = (*role);
    let _e168 = (*role);
    let _e173 = unnamed.packed_indices[(_e166 / 4u)][(_e168 % 4u)];
    let _e176 = (*role);
    let _e178 = (*role);
    let _e183 = unnamed.packed_indices[(_e176 / 4u)][(_e178 % 4u)];
    let _e188 = (*uv);
    let _e189 = textureSample(wired_bindless_images[(_e173 & 4095u)], wired_bindless_samplers[((_e183 >> bitcast<u32>(12i)) & 255u)], _e188);
    c_2 = _e189;
    let _e190 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e190))) == 0i) {
        let _e195 = c_2;
        param = _e195.xyz;
        let _e197 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e197.x;
        c_2[1u] = _e197.y;
        c_2[2u] = _e197.z;
    }
    let _e204 = (*slot);
    if (lightmap_slot == (_e204 + 1i)) {
        let _e207 = c_2;
        param_1 = _e207.xyz;
        let _e209 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e209.x;
        c_2[1u] = _e209.y;
        c_2[2u] = _e209.z;
    }
    let _e216 = c_2;
    return _e216;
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
    var phi_687_: bool;

    let _e228 = (*lower);
    lo_1 = _e228.xyz;
    let _e230 = (*upper);
    hi_1 = _e230.xyz;
    let _e232 = (*ray);
    let _e235 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e232)) / max(abs(_e235), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e239 = lo_1;
    let _e240 = (*eye);
    let _e242 = inv;
    a = ((_e239 - _e240) * _e242);
    let _e244 = hi_1;
    let _e245 = (*eye);
    let _e247 = inv;
    b = ((_e244 - _e245) * _e247);
    let _e249 = a;
    let _e250 = b;
    nearT = min(_e249, _e250);
    let _e252 = a;
    let _e253 = b;
    farT = max(_e252, _e253);
    let _e256 = nearT[0u];
    let _e258 = nearT[1u];
    let _e260 = nearT[2u];
    enter = max(0f, max(_e256, max(_e258, _e260)));
    let _e265 = farT[0u];
    let _e267 = farT[1u];
    let _e269 = farT[2u];
    leave = min(1f, min(_e265, min(_e267, _e269)));
    let _e273 = leave;
    let _e274 = enter;
    if (_e273 <= _e274) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e277 = (*lower)[3u];
    let _e279 = scale;
    p = floor((vec4(_e277) / _e279));
    let _e283 = (*upper)[3u];
    let _e285 = scale;
    q = floor((vec4(_e283) / _e285));
    let _e288 = p;
    let _e289 = p;
    p = ((_e288 - (floor((_e289 / vec4(64f))) * 64f)) / vec4(63f));
    let _e297 = q;
    let _e298 = q;
    q = ((_e297 - (floor((_e298 / vec4(64f))) * 64f)) / vec4(63f));
    let _e306 = hi_1;
    let _e307 = lo_1;
    extent = ((_e306 - _e307) + vec3<f32>(0f, 0f, 128f));
    let _e310 = lo_1;
    let _e311 = p;
    let _e313 = extent;
    lightA = (_e310 + (_e311.xyz * _e313));
    let _e316 = lo_1;
    let _e317 = q;
    let _e319 = extent;
    lightB = (_e316 + (_e317.xyz * _e319));
    let _e323 = hi_1[2u];
    let _e325 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e323 - _e325) * 0.4f)));
    let _e330 = (*ray);
    distanceToSurface = max(length(_e330), 0.0001f);
    let _e333 = (*ray);
    let _e334 = distanceToSurface;
    direction = (_e333 / vec3(_e334));
    let _e337 = leave;
    let _e338 = enter;
    strideT = ((_e337 - _e338) * 0.25f);
    let _e341 = distanceToSurface;
    let _e342 = strideT;
    let _e344 = (*extinction);
    stepStops = ((_e341 * _e342) * _e344);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e346 = lo_1;
    let _e347 = (*lamp);
    let _e350 = (*lamp)[3u];
    gridLo = max(_e346, (_e347.xyz - vec3(_e350)));
    let _e354 = hi_1;
    let _e355 = (*lamp);
    let _e358 = (*lamp)[3u];
    gridHi = min(_e354, (_e355.xyz + vec3(_e358)));
    let _e362 = gridHi;
    let _e363 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e362 - _e363), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e367 = i;
        if (_e367 < 4i) {
            let _e369 = (*eye);
            let _e370 = (*ray);
            let _e371 = enter;
            let _e372 = i;
            let _e375 = strideT;
            pos = (_e369 + (_e370 * (_e371 + ((f32(_e372) + 0.5f) * _e375))));
            let _e381 = hi_1[2u];
            let _e383 = pos[2u];
            height = max((_e381 - _e383), 0f);
            let _e386 = pos;
            fold = sin(dot(_e386, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e389 = fold;
            let _e390 = pos;
            let _e392 = fold;
            strata = (_e389 * sin((dot(_e390, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e392)));
            let _e396 = height;
            let _e397 = strata;
            layer = max(0f, (_e396 * (1f + (0.32f * _e397))));
            let _e402 = edge;
            let _e403 = layer;
            let _e405 = height;
            let _e411 = strata;
            density = ((smoothstep(0f, _e402, _e403) * (0.78f + (0.42f * min((_e405 / 64f), 1f)))) * (1f + (0.22f * _e411)));
            let _e415 = transmission;
            let _e416 = stepStops;
            let _e418 = density;
            nextT = (_e415 * exp2((-(_e416) * _e418)));
            let _e422 = lightA;
            let _e423 = pos;
            da = (_e422 - _e423);
            let _e425 = lightB;
            let _e426 = pos;
            db = (_e425 - _e426);
            let _e428 = da;
            let _e429 = da;
            fallA = (16384f / (16384f + dot(_e428, _e429)));
            let _e433 = db;
            let _e434 = db;
            fallB = (16384f / (16384f + dot(_e433, _e434)));
            let _e439 = p[3u];
            let _e440 = fallA;
            let _e442 = direction;
            let _e443 = da;
            let _e446 = fallA;
            let _e453 = q[3u];
            let _e454 = fallB;
            let _e456 = direction;
            let _e457 = db;
            let _e460 = fallB;
            direct = (((_e439 * _e440) * (1f + (((0.65f * dot(_e442, _e443)) * sqrt(_e446)) / 128f))) + ((_e453 * _e454) * (1f + (((0.65f * dot(_e456, _e457)) * sqrt(_e460)) / 128f))));
            let _e468 = p[3u];
            let _e470 = q[3u];
            let _e474 = direct;
            source = ((1f - (0.12f * max(_e468, _e470))) + (1.1f * _e474));
            let _e477 = transmission;
            let _e478 = nextT;
            let _e480 = source;
            let _e482 = scatter;
            scatter = (_e482 + ((_e477 - _e478) * _e480));
            let _e484 = (*lamp);
            let _e486 = pos;
            toLamp = (_e484.xyz - _e486);
            let _e488 = toLamp;
            let _e489 = toLamp;
            d2_ = dot(_e488, _e489);
            let _e492 = (*lamp)[3u];
            let _e493 = (_e492 > 0f);
            phi_687_ = _e493;
            if _e493 {
                let _e494 = d2_;
                let _e496 = (*lamp)[3u];
                let _e498 = (*lamp)[3u];
                phi_687_ = (_e494 < (_e496 * _e498));
            }
            let _e502 = phi_687_;
            if _e502 {
                let _e503 = pos;
                let _e504 = gridLo;
                let _e506 = gridScale;
                uv_1 = clamp((((_e503 - _e504) * _e506) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e510 = uv_1;
                cell = min(floor(_e510), vec3<f32>(6f, 6f, 1f));
                let _e513 = uv_1;
                let _e514 = cell;
                w = (_e513 - _e514);
                let _e517 = cell[0u];
                x = i32(_e517);
                let _e519 = x;
                if (_e519 < 4i) {
                    let _e521 = x;
                    let _e524 = (*maskA)[(_e521 & 3i)];
                    local = _e524;
                } else {
                    let _e525 = x;
                    let _e528 = (*maskB)[(_e525 & 3i)];
                    local = _e528;
                }
                let _e529 = local;
                a0_ = _e529;
                let _e530 = x;
                if (_e530 < 3i) {
                    let _e532 = x;
                    let _e536 = (*maskA)[((_e532 + 1i) & 3i)];
                    local_1 = _e536;
                } else {
                    let _e537 = x;
                    let _e541 = (*maskB)[((_e537 + 1i) & 3i)];
                    local_1 = _e541;
                }
                let _e542 = local_1;
                a1_ = _e542;
                let _e543 = a0_;
                let _e544 = a1_;
                let _e545 = a0_;
                let _e546 = a1_;
                let _e549 = cell[1u];
                let _e552 = cell[2u];
                packedBits = ((vec4<f32>(_e543, _e544, _e545, _e546) * exp2((-(_e549) - (8f * _e552)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e558 = packedBits;
                bits = floor(_e558);
                let _e560 = bits;
                shifted = floor((_e560 * 0.5f));
                let _e563 = bits;
                let _e564 = shifted;
                let _e567 = shifted;
                let _e568 = shifted;
                let _e574 = w[1u];
                vis = mix((_e563 - (_e564 * 2f)), (_e567 - (floor((_e568 * 0.5f)) * 2f)), vec4(_e574));
                let _e577 = vis;
                let _e579 = vis;
                let _e582 = w[0u];
                slices = mix(_e577.xz, _e579.yw, vec2(_e582));
                let _e586 = slices[0u];
                let _e588 = slices[1u];
                let _e590 = w[2u];
                visibility = mix(_e586, _e588, _e590);
                let _e592 = d2_;
                let _e594 = (*lamp)[3u];
                let _e596 = (*lamp)[3u];
                radial = (1f - (_e592 / (_e594 * _e596)));
                let _e600 = direction;
                let _e601 = toLamp;
                let _e603 = d2_;
                mu = (dot(_e600, _e601) / sqrt((_e603 + 64f)));
                let _e607 = mu;
                denom = (1.2025f - (0.9f * _e607));
                let _e610 = denom;
                let _e611 = denom;
                phase = (0.7975f / (_e610 * sqrt(_e611)));
                let _e615 = transmission;
                let _e616 = nextT;
                let _e618 = visibility;
                let _e620 = radial;
                let _e622 = radial;
                let _e624 = phase;
                let _e626 = shaft;
                shaft = (_e626 + (((((_e615 - _e616) * _e618) * _e620) * _e622) * _e624));
            }
            let _e628 = nextT;
            transmission = _e628;
            continue;
        } else {
            break;
        }
        continuing {
            let _e629 = i;
            i = (_e629 + 1i);
        }
    }
    let _e631 = transmission;
    let _e632 = scatter;
    let _e633 = shaft;
    return vec3<f32>(_e631, _e632, _e633);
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
    var materialAlbedo: vec3<f32>;
    var local_2: vec3<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var upward: f32;
    var snowCoverage: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec3<f32>;
    var param_19: vec2<f32>;
    var param_20: f32;
    var orm: vec3<f32>;
    var local_3: vec3<f32>;
    var ao: f32;
    var roughness_1: f32;
    var metalness: f32;
    var ibl_n: vec3<f32>;
    var ibl_v: vec3<f32>;
    var F0_1: vec3<f32>;
    var NdotV: f32;
    var F_amb: vec3<f32>;
    var param_21: f32;
    var param_22: vec3<f32>;
    var param_23: f32;
    var R: vec3<f32>;
    var environmentBlend: f32;
    var previousPrefiltered: vec3<f32>;
    var prefiltered: vec3<f32>;
    var currentPrefiltered: vec3<f32>;
    var local_4: vec3<f32>;
    var envBRDF: vec2<f32>;
    var specularIBL: vec3<f32>;
    var gtaoUV: vec2<f32>;
    var gtao_vis: f32;
    var local_5: f32;
    var fogAmount: f32;
    var phi_1154_: bool;
    var phi_1256_: bool;

    let _e226 = unnamed.fogEyeT[3u];
    if (_e226 > 0f) {
        let _e228 = fog_tex_coord_1;
        let _e230 = unnamed.fogEyeT;
        let _e234 = unnamed.fogEyeT;
        param_2 = _e234.xyz;
        param_3 = (_e228 - _e230.xyz);
        let _e237 = unnamed.fogDistanceVector;
        param_4 = _e237;
        let _e239 = unnamed.fogDepthVector;
        param_5 = _e239;
        let _e242 = unnamed.fogEyeT[3u];
        param_6 = _e242;
        let _e244 = unnamed.fogLamp;
        param_7 = _e244;
        let _e246 = unnamed.fogMaskA;
        param_8 = _e246;
        let _e248 = unnamed.fogMaskB;
        param_9 = _e248;
        let _e249 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e249;
        let _e251 = transfer[0u];
        opacity = (1f - _e251);
        let _e254 = unnamed.fogColor;
        let _e257 = transfer[1u];
        let _e260 = unnamed.fogRgb;
        let _e263 = transfer[2u];
        let _e266 = opacity;
        let _e269 = (((_e254.xyz * _e257) + (_e260.xyz * _e263)) / vec3(max(_e266, 0.000001f)));
        let _e270 = opacity;
        let _e273 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e269.x, _e269.y, _e269.z, (_e270 * _e273));
    } else {
        let _e282 = unnamed.packed_indices[0i][3u];
        let _e288 = unnamed.packed_indices[0i][3u];
        let _e293 = fog_tex_coord_1;
        let _e295 = textureSample(wired_bindless_images[(_e282 & 4095u)], wired_bindless_samplers[((_e288 >> bitcast<u32>(12i)) & 255u)], _e293.xy);
        let _e297 = unnamed.fogColor;
        fog = (_e295 * _e297);
    }
    let _e299 = frag_color0In_1;
    param_10 = _e299.xyz;
    let _e301 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e303 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e301.x, _e301.y, _e301.z, _e303);
    param_11 = 0u;
    let _e308 = frag_tex_coord0_1;
    param_12 = _e308;
    param_13 = 0i;
    let _e309 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e309;
    param_14 = 1u;
    let _e310 = frag_tex_coord1_1;
    param_15 = _e310;
    param_16 = 1i;
    let _e311 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e311;
    if override_type_3_ {
        let _e312 = sampledColor1_;
        local_2 = _e312.xyz;
    } else {
        let _e314 = sampledColor0_;
        local_2 = _e314.xyz;
    }
    let _e316 = local_2;
    materialAlbedo = _e316;
    let _e317 = sampledColor0_;
    let _e318 = frag_color0_;
    color0_ = (_e317 * _e318);
    if override_type_3_1 {
        let _e320 = sampledColor1_;
        color1_ = _e320;
        let _e321 = color0_;
        let _e323 = color1_;
        let _e325 = (_e321.xyz + _e323.xyz);
        let _e327 = color0_[3u];
        let _e329 = color1_[3u];
        base = vec4<f32>(_e325.x, _e325.y, _e325.z, (_e327 * _e329));
    } else {
        if override_type_3_2 {
            let _e335 = sampledColor1_;
            let _e336 = frag_color0_;
            color1_1 = (_e335 * _e336);
            let _e338 = color0_;
            let _e340 = color1_1;
            let _e342 = (_e338.xyz + _e340.xyz);
            let _e344 = color0_[3u];
            let _e346 = color1_1[3u];
            base = vec4<f32>(_e342.x, _e342.y, _e342.z, (_e344 * _e346));
        } else {
            let _e352 = sampledColor1_;
            color1_2 = _e352;
            let _e353 = color0_;
            let _e355 = color1_2;
            let _e357 = (_e353.xyz * _e355.xyz);
            base[0u] = _e357.x;
            base[1u] = _e357.y;
            base[2u] = _e357.z;
            let _e365 = color0_[3u];
            let _e367 = color1_2[3u];
            base[3u] = (_e365 * _e367);
        }
    }
    phi_1154_ = override_type_3_3;
    if override_type_3_3 {
        let _e371 = unnamed.worldLightParams;
        phi_1154_ = any((_e371.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e376 = phi_1154_;
    if _e376 {
        let _e379 = unnamed.worldLightParams[1u];
        wetness = clamp(_e379, 0f, 1f);
        let _e383 = unnamed.worldLightParams[2u];
        frost = clamp(_e383, 0f, 1f);
        let _e385 = base;
        luminance = dot(_e385.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e388 = wetness;
        let _e390 = base;
        let _e392 = (_e390.xyz * mix(1f, 0.82f, _e388));
        base[0u] = _e392.x;
        base[1u] = _e392.y;
        base[2u] = _e392.z;
        let _e399 = base;
        let _e401 = luminance;
        let _e403 = luminance;
        let _e405 = luminance;
        let _e407 = frost;
        let _e410 = mix(_e399.xyz, vec3<f32>((_e401 * 0.88f), (_e403 * 0.94f), _e405), vec3((_e407 * 0.55f)));
        base[0u] = _e410.x;
        base[1u] = _e410.y;
        base[2u] = _e410.z;
        let _e417 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e417).z);
        let _e423 = unnamed.worldLightParams[3u];
        let _e425 = upward;
        snowCoverage = (clamp(_e423, 0f, 1f) * _e425);
        let _e427 = base;
        let _e429 = snowCoverage;
        let _e432 = mix(_e427.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e429 * 0.82f)));
        base[0u] = _e432.x;
        base[1u] = _e432.y;
        base[2u] = _e432.z;
    }
    let _e441 = unnamed.materialFactors[0u];
    if (_e441 >= 0f) {
        let _e444 = unnamed.materialBaseColor;
        let _e445 = base;
        base = (_e445 * _e444);
    }
    let _e450 = unnamed.packed_indices[2i][3u];
    let _e452 = ((_e450 != 0u) && override_type_3_4);
    phi_1256_ = _e452;
    if _e452 {
        let _e453 = textureDimensions(gtaoMap, 0i);
        phi_1256_ = (vec2<i32>(_e453).x > 8i);
    }
    let _e458 = phi_1256_;
    if _e458 {
        let _e459 = sampledColor0_;
        tint_1 = _e459.xyz;
        if override_type_3_5 {
            let _e461 = sampledColor1_;
            tint_1 = _e461.xyz;
        }
        let _e463 = sampledColor0_;
        baked_1 = _e463.xyz;
        if override_type_3_6 {
            let _e465 = sampledColor1_;
            baked_1 = _e465.xyz;
        }
        let _e467 = gl_FragCoord_1;
        let _e470 = textureLoad(gtaoMap, vec2<i32>(_e467.xy), 0i);
        let _e471 = tint_1;
        param_17 = _e471;
        let _e472 = baked_1;
        param_18 = _e472;
        param_19 = _e470.xy;
        let _e475 = gl_FragCoord_1[3u];
        param_20 = _e475;
        let _e476 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
        let _e477 = base;
        let _e479 = (_e477.xyz * _e476);
        base[0u] = _e479.x;
        base[1u] = _e479.y;
        base[2u] = _e479.z;
    }
    let _e486 = color0_;
    let _e489 = unnamed.emissionRadiance;
    let _e492 = base;
    let _e494 = (_e492.xyz + (_e486.xyz * _e489.xyz));
    base[0u] = _e494.x;
    base[1u] = _e494.y;
    base[2u] = _e494.z;
    if override_type_3_7 {
        if override_type_3_8 {
            let _e504 = unnamed.packed_indices[2i][0u];
            let _e510 = unnamed.packed_indices[2i][0u];
            let _e515 = frag_tex_coord0_1;
            let _e516 = textureSample(wired_bindless_images[(_e504 & 4095u)], wired_bindless_samplers[((_e510 >> bitcast<u32>(12i)) & 255u)], _e515);
            local_3 = _e516.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e518 = local_3;
        orm = _e518;
        let _e520 = orm[0u];
        let _e523 = unnamed.materialFactors[2u];
        ao = mix(1f, _e520, clamp(_e523, 0f, 1f));
        let _e527 = orm[1u];
        let _e530 = unnamed.materialFactors[1u];
        let _e534 = unnamed.worldLightParams[1u];
        let _e539 = unnamed.worldLightParams[2u];
        let _e544 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e527 * _e530) - (0.35f * _e534)) + (0.3f * _e539)) + (0.4f * _e544)), 0.04f, 1f);
        let _e549 = orm[2u];
        let _e552 = unnamed.materialFactors[0u];
        metalness = clamp((_e549 * _e552), 0f, 1f);
        let _e555 = ibl_N_1;
        ibl_n = normalize(_e555);
        let _e557 = ibl_V_1;
        ibl_v = normalize(_e557);
        let _e559 = materialAlbedo;
        let _e561 = unnamed.materialBaseColor;
        let _e564 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e559 * _e561.xyz), vec3(_e564));
        let _e567 = ibl_n;
        let _e568 = ibl_v;
        NdotV = max(dot(_e567, _e568), 0f);
        let _e571 = NdotV;
        param_21 = _e571;
        let _e572 = F0_1;
        param_22 = _e572;
        let _e573 = roughness_1;
        param_23 = _e573;
        let _e574 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_21), (&param_22), (&param_23));
        F_amb = _e574;
        let _e575 = ibl_v;
        let _e577 = ibl_n;
        R = reflect(-(_e575), _e577);
        let _e581 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e581, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e583 = environmentBlend;
        if (_e583 < 1f) {
            let _e585 = R;
            let _e586 = roughness_1;
            let _e587 = textureNumLevels(previousRadianceCube);
            let _e592 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e585, (_e586 * f32((i32(_e587) - 1i))));
            previousPrefiltered = _e592.xyz;
        }
        let _e594 = previousPrefiltered;
        prefiltered = _e594;
        let _e595 = environmentBlend;
        if (_e595 > 0f) {
            let _e597 = R;
            let _e598 = roughness_1;
            let _e599 = textureNumLevels(radianceCube);
            let _e604 = textureSampleLevel(radianceCube, radianceCube_sampler, _e597, (_e598 * f32((i32(_e599) - 1i))));
            currentPrefiltered = _e604.xyz;
            let _e606 = environmentBlend;
            if (_e606 == 1f) {
                let _e608 = currentPrefiltered;
                local_4 = _e608;
            } else {
                let _e609 = previousPrefiltered;
                let _e610 = currentPrefiltered;
                let _e611 = environmentBlend;
                local_4 = mix(_e609, _e610, vec3(_e611));
            }
            let _e614 = local_4;
            prefiltered = _e614;
        }
        let _e615 = NdotV;
        let _e616 = roughness_1;
        let _e618 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e615, _e616), 0f);
        envBRDF = _e618.xy;
        let _e620 = prefiltered;
        let _e621 = F_amb;
        let _e623 = envBRDF[0u];
        let _e626 = envBRDF[1u];
        let _e630 = ao;
        specularIBL = ((_e620 * ((_e621 * _e623) + vec3(_e626))) * _e630);
        let _e632 = gl_FragCoord_1;
        let _e634 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e632.xy / vec2<f32>(vec2<i32>(_e634)));
        let _e641 = unnamed.packed_indices[2i][3u];
        if (_e641 != 0u) {
            let _e643 = gtaoUV;
            let _e644 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e643, 0f);
            local_5 = _e644.x;
        } else {
            local_5 = 1f;
        }
        let _e646 = local_5;
        gtao_vis = _e646;
        let _e647 = gtao_vis;
        let _e648 = specularIBL;
        specularIBL = (_e648 * _e647);
        let _e650 = specularIBL;
        let _e651 = base;
        let _e653 = (_e651.xyz + _e650);
        base[0u] = _e653.x;
        base[1u] = _e653.y;
        base[2u] = _e653.z;
    }
    let _e660 = wired_advanced_fog_enabled_u0028_();
    if _e660 {
        let _e661 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e661;
        if override_type_3_9 {
            let _e662 = fogAmount;
            let _e664 = base;
            let _e666 = (_e664.xyz * (1f - _e662));
            base[0u] = _e666.x;
            base[1u] = _e666.y;
            base[2u] = _e666.z;
        } else {
            if override_type_3_10 {
                let _e673 = fogAmount;
                let _e675 = base;
                base = (_e675 * (1f - _e673));
            } else {
                if override_type_3_11 {
                    let _e677 = fogAmount;
                    let _e680 = base[3u];
                    base[3u] = (_e680 * (1f - _e677));
                } else {
                    let _e683 = base;
                    let _e686 = unnamed.advancedFogColorDensity;
                    let _e688 = fogAmount;
                    let _e690 = mix(_e683.xyz, _e686.xyz, vec3(_e688));
                    base[0u] = _e690.x;
                    base[1u] = _e690.y;
                    base[2u] = _e690.z;
                }
            }
        }
    } else {
        if override_type_3_12 {
            let _e697 = base;
            let _e700 = fog[3u];
            let _e702 = (_e697.xyz * (1f - _e700));
            base[0u] = _e702.x;
            base[1u] = _e702.y;
            base[2u] = _e702.z;
        } else {
            if override_type_3_13 {
                let _e709 = base;
                let _e711 = fog[3u];
                base = (_e709 * (1f - _e711));
            } else {
                if override_type_3_14 {
                    let _e715 = base[3u];
                    let _e717 = fog[3u];
                    base[3u] = (_e715 * (1f - _e717));
                } else {
                    let _e721 = base;
                    let _e722 = fog;
                    let _e724 = fog[3u];
                    base = mix(_e721, _e722, vec4(_e724));
                }
            }
        }
    }
    if override_type_3_15 {
        let _e728 = base[3u];
        if (_e728 == 0f) {
            discard;
        }
    } else {
        if override_type_3_16 {
            let _e730 = base;
            let _e732 = base;
            if (dot(_e730.xyz, _e732.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e736 = base;
    out_color = _e736;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e15 = out_color;
    return _e15;
}
