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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e146 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e146 + 0.5f));
    let _e151 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e153 = fogType;
    let _e156 = fogType;
    return (((_e151 > 0.5f) && (_e153 >= 1i)) && (_e156 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e146 = wired_advanced_fog_enabled_u0028_();
    if !(_e146) {
        return 0f;
    }
    let _e149 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e149, 0.000001f));
    let _e154 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e154 + 0.5f));
    let _e157 = fogType_1;
    if (_e157 == 1i) {
        let _e161 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e161 <= 0f) {
            return 0f;
        }
        let _e163 = viewDepth;
        let _e166 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e163 / _e166), 0f, 1f);
    }
    let _e171 = unnamed.advancedFogColorDensity[3u];
    let _e173 = viewDepth;
    opticalDepth = (max(_e171, 0f) * _e173);
    let _e175 = fogType_1;
    if (_e175 == 2i) {
        let _e177 = opticalDepth;
        return clamp((1f - exp(-(_e177))), 0f, 1f);
    }
    let _e182 = opticalDepth;
    let _e183 = opticalDepth;
    return clamp((1f - exp(-((_e182 * _e183)))), 0f, 1f);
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

    let _e156 = (*hist)[1u];
    let _e157 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e156 * _e157) - 1f))));
    let _e164 = (*hist)[0u];
    raw = clamp(_e164, 0f, 1f);
    let _e166 = raw;
    let _e167 = raw;
    let _e171 = confidence;
    v = mix(1f, (_e166 * (0.35f + (0.65f * _e167))), _e171);
    let _e173 = (*tint);
    c = clamp(_e173, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e175 = c;
    let _e178 = v;
    let _e180 = c;
    let _e184 = v;
    let _e186 = c;
    let _e190 = v;
    bounce = (((((((((_e175 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e178) - (_e180 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e184) + (_e186 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e190);
    let _e192 = (*baked);
    light = dot(_e192, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e194 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e194)));
    let _e198 = weight;
    let _e200 = v;
    let _e202 = v;
    gain = (1f - (((0.72f * _e198) * _e200) * (1f - _e202)));
    let _e206 = gain;
    let _e207 = bounce;
    let _e208 = v;
    let _e211 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e207, vec3(_e208), vec3<f32>(1f, 1f, 1f)), vec3(_e211)) * _e206);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e146 = (*rgb);
    let _e149 = unnamed.worldLightParams[0u];
    boosted = (_e146 * _e149);
    let _e152 = boosted[0u];
    let _e154 = boosted[1u];
    let _e156 = boosted[2u];
    peak = max(_e152, max(_e154, _e156));
    let _e159 = peak;
    if (_e159 > 1f) {
        let _e161 = peak;
        let _e162 = boosted;
        boosted = (_e162 / vec3(_e161));
    }
    let _e165 = boosted;
    return _e165;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e147 = (*c_1);
    (*c_1) = max(_e147, vec3<f32>(0f, 0f, 0f));
    let _e149 = (*c_1);
    cutoff = (_e149 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e151 = (*c_1);
    lo = (_e151 / vec3(12.92f));
    let _e154 = (*c_1);
    hi = pow(((_e154 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e159 = hi;
    let _e160 = lo;
    let _e161 = cutoff;
    return mix(_e159, _e160, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e161));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e149 = (*role);
    let _e151 = (*role);
    let _e156 = unnamed.packed_indices[(_e149 / 4u)][(_e151 % 4u)];
    let _e159 = (*role);
    let _e161 = (*role);
    let _e166 = unnamed.packed_indices[(_e159 / 4u)][(_e161 % 4u)];
    let _e171 = (*uv);
    let _e172 = textureSample(wired_bindless_images[(_e156 & 4095u)], wired_bindless_samplers[((_e166 >> bitcast<u32>(12i)) & 255u)], _e171);
    c_2 = _e172;
    let _e173 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e173))) == 0i) {
        let _e178 = c_2;
        param = _e178.xyz;
        let _e180 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e180.x;
        c_2[1u] = _e180.y;
        c_2[2u] = _e180.z;
    }
    let _e187 = (*slot);
    if (lightmap_slot == (_e187 + 1i)) {
        let _e190 = c_2;
        param_1 = _e190.xyz;
        let _e192 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e192.x;
        c_2[1u] = _e192.y;
        c_2[2u] = _e192.z;
    }
    let _e199 = c_2;
    return _e199;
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

    let _e211 = (*lower);
    lo_1 = _e211.xyz;
    let _e213 = (*upper);
    hi_1 = _e213.xyz;
    let _e215 = (*ray);
    let _e218 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e215)) / max(abs(_e218), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e222 = lo_1;
    let _e223 = (*eye);
    let _e225 = inv;
    a = ((_e222 - _e223) * _e225);
    let _e227 = hi_1;
    let _e228 = (*eye);
    let _e230 = inv;
    b = ((_e227 - _e228) * _e230);
    let _e232 = a;
    let _e233 = b;
    nearT = min(_e232, _e233);
    let _e235 = a;
    let _e236 = b;
    farT = max(_e235, _e236);
    let _e239 = nearT[0u];
    let _e241 = nearT[1u];
    let _e243 = nearT[2u];
    enter = max(0f, max(_e239, max(_e241, _e243)));
    let _e248 = farT[0u];
    let _e250 = farT[1u];
    let _e252 = farT[2u];
    leave = min(1f, min(_e248, min(_e250, _e252)));
    let _e256 = leave;
    let _e257 = enter;
    if (_e256 <= _e257) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e260 = (*lower)[3u];
    let _e262 = scale;
    p = floor((vec4(_e260) / _e262));
    let _e266 = (*upper)[3u];
    let _e268 = scale;
    q = floor((vec4(_e266) / _e268));
    let _e271 = p;
    let _e272 = p;
    p = ((_e271 - (floor((_e272 / vec4(64f))) * 64f)) / vec4(63f));
    let _e280 = q;
    let _e281 = q;
    q = ((_e280 - (floor((_e281 / vec4(64f))) * 64f)) / vec4(63f));
    let _e289 = hi_1;
    let _e290 = lo_1;
    extent = ((_e289 - _e290) + vec3<f32>(0f, 0f, 128f));
    let _e293 = lo_1;
    let _e294 = p;
    let _e296 = extent;
    lightA = (_e293 + (_e294.xyz * _e296));
    let _e299 = lo_1;
    let _e300 = q;
    let _e302 = extent;
    lightB = (_e299 + (_e300.xyz * _e302));
    let _e306 = hi_1[2u];
    let _e308 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e306 - _e308) * 0.4f)));
    let _e313 = (*ray);
    distanceToSurface = max(length(_e313), 0.0001f);
    let _e316 = (*ray);
    let _e317 = distanceToSurface;
    direction = (_e316 / vec3(_e317));
    let _e320 = leave;
    let _e321 = enter;
    strideT = ((_e320 - _e321) * 0.25f);
    let _e324 = distanceToSurface;
    let _e325 = strideT;
    let _e327 = (*extinction);
    stepStops = ((_e324 * _e325) * _e327);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e329 = lo_1;
    let _e330 = (*lamp);
    let _e333 = (*lamp)[3u];
    gridLo = max(_e329, (_e330.xyz - vec3(_e333)));
    let _e337 = hi_1;
    let _e338 = (*lamp);
    let _e341 = (*lamp)[3u];
    gridHi = min(_e337, (_e338.xyz + vec3(_e341)));
    let _e345 = gridHi;
    let _e346 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e345 - _e346), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e350 = i;
        if (_e350 < 4i) {
            let _e352 = (*eye);
            let _e353 = (*ray);
            let _e354 = enter;
            let _e355 = i;
            let _e358 = strideT;
            pos = (_e352 + (_e353 * (_e354 + ((f32(_e355) + 0.5f) * _e358))));
            let _e364 = hi_1[2u];
            let _e366 = pos[2u];
            height = max((_e364 - _e366), 0f);
            let _e369 = pos;
            fold = sin(dot(_e369, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e372 = fold;
            let _e373 = pos;
            let _e375 = fold;
            strata = (_e372 * sin((dot(_e373, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e375)));
            let _e379 = height;
            let _e380 = strata;
            layer = max(0f, (_e379 * (1f + (0.32f * _e380))));
            let _e385 = edge;
            let _e386 = layer;
            let _e388 = height;
            let _e394 = strata;
            density = ((smoothstep(0f, _e385, _e386) * (0.78f + (0.42f * min((_e388 / 64f), 1f)))) * (1f + (0.22f * _e394)));
            let _e398 = transmission;
            let _e399 = stepStops;
            let _e401 = density;
            nextT = (_e398 * exp2((-(_e399) * _e401)));
            let _e405 = lightA;
            let _e406 = pos;
            da = (_e405 - _e406);
            let _e408 = lightB;
            let _e409 = pos;
            db = (_e408 - _e409);
            let _e411 = da;
            let _e412 = da;
            fallA = (16384f / (16384f + dot(_e411, _e412)));
            let _e416 = db;
            let _e417 = db;
            fallB = (16384f / (16384f + dot(_e416, _e417)));
            let _e422 = p[3u];
            let _e423 = fallA;
            let _e425 = direction;
            let _e426 = da;
            let _e429 = fallA;
            let _e436 = q[3u];
            let _e437 = fallB;
            let _e439 = direction;
            let _e440 = db;
            let _e443 = fallB;
            direct = (((_e422 * _e423) * (1f + (((0.65f * dot(_e425, _e426)) * sqrt(_e429)) / 128f))) + ((_e436 * _e437) * (1f + (((0.65f * dot(_e439, _e440)) * sqrt(_e443)) / 128f))));
            let _e451 = p[3u];
            let _e453 = q[3u];
            let _e457 = direct;
            source = ((1f - (0.12f * max(_e451, _e453))) + (1.1f * _e457));
            let _e460 = transmission;
            let _e461 = nextT;
            let _e463 = source;
            let _e465 = scatter;
            scatter = (_e465 + ((_e460 - _e461) * _e463));
            let _e467 = (*lamp);
            let _e469 = pos;
            toLamp = (_e467.xyz - _e469);
            let _e471 = toLamp;
            let _e472 = toLamp;
            d2_ = dot(_e471, _e472);
            let _e475 = (*lamp)[3u];
            let _e476 = (_e475 > 0f);
            phi_655_ = _e476;
            if _e476 {
                let _e477 = d2_;
                let _e479 = (*lamp)[3u];
                let _e481 = (*lamp)[3u];
                phi_655_ = (_e477 < (_e479 * _e481));
            }
            let _e485 = phi_655_;
            if _e485 {
                let _e486 = pos;
                let _e487 = gridLo;
                let _e489 = gridScale;
                uv_1 = clamp((((_e486 - _e487) * _e489) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e493 = uv_1;
                cell = min(floor(_e493), vec3<f32>(6f, 6f, 1f));
                let _e496 = uv_1;
                let _e497 = cell;
                w = (_e496 - _e497);
                let _e500 = cell[0u];
                x = i32(_e500);
                let _e502 = x;
                if (_e502 < 4i) {
                    let _e504 = x;
                    let _e507 = (*maskA)[(_e504 & 3i)];
                    local = _e507;
                } else {
                    let _e508 = x;
                    let _e511 = (*maskB)[(_e508 & 3i)];
                    local = _e511;
                }
                let _e512 = local;
                a0_ = _e512;
                let _e513 = x;
                if (_e513 < 3i) {
                    let _e515 = x;
                    let _e519 = (*maskA)[((_e515 + 1i) & 3i)];
                    local_1 = _e519;
                } else {
                    let _e520 = x;
                    let _e524 = (*maskB)[((_e520 + 1i) & 3i)];
                    local_1 = _e524;
                }
                let _e525 = local_1;
                a1_ = _e525;
                let _e526 = a0_;
                let _e527 = a1_;
                let _e528 = a0_;
                let _e529 = a1_;
                let _e532 = cell[1u];
                let _e535 = cell[2u];
                packedBits = ((vec4<f32>(_e526, _e527, _e528, _e529) * exp2((-(_e532) - (8f * _e535)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e541 = packedBits;
                bits = floor(_e541);
                let _e543 = bits;
                shifted = floor((_e543 * 0.5f));
                let _e546 = bits;
                let _e547 = shifted;
                let _e550 = shifted;
                let _e551 = shifted;
                let _e557 = w[1u];
                vis = mix((_e546 - (_e547 * 2f)), (_e550 - (floor((_e551 * 0.5f)) * 2f)), vec4(_e557));
                let _e560 = vis;
                let _e562 = vis;
                let _e565 = w[0u];
                slices = mix(_e560.xz, _e562.yw, vec2(_e565));
                let _e569 = slices[0u];
                let _e571 = slices[1u];
                let _e573 = w[2u];
                visibility = mix(_e569, _e571, _e573);
                let _e575 = d2_;
                let _e577 = (*lamp)[3u];
                let _e579 = (*lamp)[3u];
                radial = (1f - (_e575 / (_e577 * _e579)));
                let _e583 = direction;
                let _e584 = toLamp;
                let _e586 = d2_;
                mu = (dot(_e583, _e584) / sqrt((_e586 + 64f)));
                let _e590 = mu;
                denom = (1.2025f - (0.9f * _e590));
                let _e593 = denom;
                let _e594 = denom;
                phase = (0.7975f / (_e593 * sqrt(_e594)));
                let _e598 = transmission;
                let _e599 = nextT;
                let _e601 = visibility;
                let _e603 = radial;
                let _e605 = radial;
                let _e607 = phase;
                let _e609 = shaft;
                shaft = (_e609 + (((((_e598 - _e599) * _e601) * _e603) * _e605) * _e607));
            }
            let _e611 = nextT;
            transmission = _e611;
            continue;
        } else {
            break;
        }
        continuing {
            let _e612 = i;
            i = (_e612 + 1i);
        }
    }
    let _e614 = transmission;
    let _e615 = scatter;
    let _e616 = shaft;
    return vec3<f32>(_e614, _e615, _e616);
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
    var frag_color: vec4<f32>;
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
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec2<f32>;
    var param_19: f32;
    var fogAmount: f32;
    var phi_1108_: bool;
    var phi_1183_: bool;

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
    param_10 = 0u;
    let _e253 = frag_tex_coord0_1;
    param_11 = _e253;
    param_12 = 0i;
    let _e254 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e254;
    param_13 = 1u;
    let _e255 = frag_tex_coord1_1;
    param_14 = _e255;
    param_15 = 1i;
    let _e256 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e256;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e261 = sampledColor0_;
    let _e262 = frag_color;
    color0_ = (_e261 * _e262);
    if override_type_3_ {
        let _e264 = sampledColor1_;
        color1_ = _e264;
        let _e265 = color0_;
        let _e267 = color1_;
        let _e269 = (_e265.xyz + _e267.xyz);
        let _e271 = color0_[3u];
        let _e273 = color1_[3u];
        base = vec4<f32>(_e269.x, _e269.y, _e269.z, (_e271 * _e273));
    } else {
        if override_type_3_1 {
            let _e279 = sampledColor1_;
            let _e280 = frag_color;
            color1_1 = (_e279 * _e280);
            let _e282 = color0_;
            let _e284 = color1_1;
            let _e286 = (_e282.xyz + _e284.xyz);
            let _e288 = color0_[3u];
            let _e290 = color1_1[3u];
            base = vec4<f32>(_e286.x, _e286.y, _e286.z, (_e288 * _e290));
        } else {
            let _e296 = sampledColor1_;
            let _e297 = frag_color;
            color1_2 = (_e296 * _e297);
            let _e299 = color0_;
            let _e301 = color1_2;
            let _e303 = (_e299.xyz * _e301.xyz);
            base[0u] = _e303.x;
            base[1u] = _e303.y;
            base[2u] = _e303.z;
            let _e311 = color0_[3u];
            let _e313 = color1_2[3u];
            base[3u] = (_e311 * _e313);
        }
    }
    phi_1108_ = override_type_3_2;
    if override_type_3_2 {
        let _e317 = unnamed.worldLightParams;
        phi_1108_ = any((_e317.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e322 = phi_1108_;
    if _e322 {
        let _e325 = unnamed.worldLightParams[1u];
        wetness = clamp(_e325, 0f, 1f);
        let _e329 = unnamed.worldLightParams[2u];
        frost = clamp(_e329, 0f, 1f);
        let _e331 = base;
        luminance = dot(_e331.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e334 = wetness;
        let _e336 = base;
        let _e338 = (_e336.xyz * mix(1f, 0.82f, _e334));
        base[0u] = _e338.x;
        base[1u] = _e338.y;
        base[2u] = _e338.z;
        let _e345 = base;
        let _e347 = luminance;
        let _e349 = luminance;
        let _e351 = luminance;
        let _e353 = frost;
        let _e356 = mix(_e345.xyz, vec3<f32>((_e347 * 0.88f), (_e349 * 0.94f), _e351), vec3((_e353 * 0.55f)));
        base[0u] = _e356.x;
        base[1u] = _e356.y;
        base[2u] = _e356.z;
    }
    let _e365 = unnamed.materialFactors[0u];
    if (_e365 >= 0f) {
        let _e368 = unnamed.materialBaseColor;
        let _e369 = base;
        base = (_e369 * _e368);
    }
    let _e374 = unnamed.packed_indices[2i][3u];
    let _e376 = ((_e374 != 0u) && override_type_3_3);
    phi_1183_ = _e376;
    if _e376 {
        let _e377 = textureDimensions(gtaoMap, 0i);
        phi_1183_ = (vec2<i32>(_e377).x > 8i);
    }
    let _e382 = phi_1183_;
    if _e382 {
        let _e383 = sampledColor0_;
        tint_1 = _e383.xyz;
        if override_type_3_4 {
            let _e385 = sampledColor1_;
            tint_1 = _e385.xyz;
        }
        let _e387 = sampledColor0_;
        baked_1 = _e387.xyz;
        if override_type_3_5 {
            let _e389 = sampledColor1_;
            baked_1 = _e389.xyz;
        }
        let _e391 = gl_FragCoord_1;
        let _e394 = textureLoad(gtaoMap, vec2<i32>(_e391.xy), 0i);
        let _e395 = tint_1;
        param_16 = _e395;
        let _e396 = baked_1;
        param_17 = _e396;
        param_18 = _e394.xy;
        let _e399 = gl_FragCoord_1[3u];
        param_19 = _e399;
        let _e400 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19));
        let _e401 = base;
        let _e403 = (_e401.xyz * _e400);
        base[0u] = _e403.x;
        base[1u] = _e403.y;
        base[2u] = _e403.z;
    }
    let _e410 = color0_;
    let _e413 = unnamed.emissionRadiance;
    let _e416 = base;
    let _e418 = (_e416.xyz + (_e410.xyz * _e413.xyz));
    base[0u] = _e418.x;
    base[1u] = _e418.y;
    base[2u] = _e418.z;
    let _e425 = wired_advanced_fog_enabled_u0028_();
    if _e425 {
        let _e426 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e426;
        if override_type_3_6 {
            let _e427 = fogAmount;
            let _e429 = base;
            let _e431 = (_e429.xyz * (1f - _e427));
            base[0u] = _e431.x;
            base[1u] = _e431.y;
            base[2u] = _e431.z;
        } else {
            if override_type_3_7 {
                let _e438 = fogAmount;
                let _e440 = base;
                base = (_e440 * (1f - _e438));
            } else {
                if override_type_3_8 {
                    let _e442 = fogAmount;
                    let _e445 = base[3u];
                    base[3u] = (_e445 * (1f - _e442));
                } else {
                    let _e448 = base;
                    let _e451 = unnamed.advancedFogColorDensity;
                    let _e453 = fogAmount;
                    let _e455 = mix(_e448.xyz, _e451.xyz, vec3(_e453));
                    base[0u] = _e455.x;
                    base[1u] = _e455.y;
                    base[2u] = _e455.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e462 = base;
            let _e465 = fog[3u];
            let _e467 = (_e462.xyz * (1f - _e465));
            base[0u] = _e467.x;
            base[1u] = _e467.y;
            base[2u] = _e467.z;
        } else {
            if override_type_3_10 {
                let _e474 = base;
                let _e476 = fog[3u];
                base = (_e474 * (1f - _e476));
            } else {
                if override_type_3_11 {
                    let _e480 = base[3u];
                    let _e482 = fog[3u];
                    base[3u] = (_e480 * (1f - _e482));
                } else {
                    let _e486 = base;
                    let _e487 = fog;
                    let _e489 = fog[3u];
                    base = mix(_e486, _e487, vec4(_e489));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e493 = base[3u];
        if (_e493 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e495 = base;
            let _e497 = base;
            if (dot(_e495.xyz, _e497.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e501 = base;
    out_color = _e501;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e9 = out_color;
    return _e9;
}
