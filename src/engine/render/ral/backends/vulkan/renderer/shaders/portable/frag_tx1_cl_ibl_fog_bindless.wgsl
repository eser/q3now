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
override override_type_3_3: bool = (override_type_3_1 || override_type_3_2);
override override_type_3_4: bool = (tex_mode == 3i);
override override_type_3_5: bool = (tex_mode == 4i);
override override_type_3_6: bool = (tex_mode == 5i);
override override_type_3_7: bool = (tex_mode == 6i);
override override_type_3_8: bool = (tex_mode == 7i);
override override_type_3_9: bool = (lightmap_slot != 0i);
override override_type_3_10: bool = (lightmap_slot != 0i);
override override_type_3_11: bool = (lightmap_slot == 1i);
override override_type_3_12: bool = (lightmap_slot == 2i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_13: bool = (ibl_enabled != 0i);
override override_type_3_14: bool = (ibl_enabled == 1i);
@id(10) override acff: i32 = 0i;
override override_type_3_15: bool = (acff == 1i);
override override_type_3_16: bool = (acff == 2i);
override override_type_3_17: bool = (acff == 3i);
override override_type_3_18: bool = (acff == 1i);
override override_type_3_19: bool = (acff == 2i);
override override_type_3_20: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_21: bool = (discard_mode == 1i);
override override_type_3_22: bool = (discard_mode == 2i);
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

    let _e170 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e170 + 0.5f));
    let _e175 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e177 = fogType;
    let _e180 = fogType;
    return (((_e175 > 0.5f) && (_e177 >= 1i)) && (_e180 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e170 = wired_advanced_fog_enabled_u0028_();
    if !(_e170) {
        return 0f;
    }
    let _e173 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e173, 0.000001f));
    let _e178 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e178 + 0.5f));
    let _e181 = fogType_1;
    if (_e181 == 1i) {
        let _e185 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e185 <= 0f) {
            return 0f;
        }
        let _e187 = viewDepth;
        let _e190 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e187 / _e190), 0f, 1f);
    }
    let _e195 = unnamed.advancedFogColorDensity[3u];
    let _e197 = viewDepth;
    opticalDepth = (max(_e195, 0f) * _e197);
    let _e199 = fogType_1;
    if (_e199 == 2i) {
        let _e201 = opticalDepth;
        return clamp((1f - exp(-(_e201))), 0f, 1f);
    }
    let _e206 = opticalDepth;
    let _e207 = opticalDepth;
    return clamp((1f - exp(-((_e206 * _e207)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e173 = (*cosTheta);
    t = (1f - _e173);
    let _e175 = t;
    let _e176 = t;
    t2_ = (_e175 * _e176);
    let _e178 = (*roughness);
    let _e181 = (*F0_);
    Fmax = max(vec3((1f - _e178)), _e181);
    let _e183 = (*F0_);
    let _e184 = Fmax;
    let _e185 = (*F0_);
    let _e187 = t2_;
    let _e188 = t2_;
    let _e190 = t;
    return (_e183 + ((_e184 - _e185) * ((_e187 * _e188) * _e190)));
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

    let _e180 = (*hist)[1u];
    let _e181 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e180 * _e181) - 1f))));
    let _e188 = (*hist)[0u];
    raw = clamp(_e188, 0f, 1f);
    let _e190 = raw;
    let _e191 = raw;
    let _e195 = confidence;
    v = mix(1f, (_e190 * (0.35f + (0.65f * _e191))), _e195);
    let _e197 = (*tint);
    c = clamp(_e197, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e199 = c;
    let _e202 = v;
    let _e204 = c;
    let _e208 = v;
    let _e210 = c;
    let _e214 = v;
    bounce = (((((((((_e199 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e202) - (_e204 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e208) + (_e210 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e214);
    let _e216 = (*baked);
    light = dot(_e216, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e218 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e218)));
    let _e222 = weight;
    let _e224 = v;
    let _e226 = v;
    gain = (1f - (((0.72f * _e222) * _e224) * (1f - _e226)));
    let _e230 = gain;
    let _e231 = bounce;
    let _e232 = v;
    let _e235 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e231, vec3(_e232), vec3<f32>(1f, 1f, 1f)), vec3(_e235)) * _e230);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e170 = (*rgb);
    let _e173 = unnamed.worldLightParams[0u];
    boosted = (_e170 * _e173);
    let _e176 = boosted[0u];
    let _e178 = boosted[1u];
    let _e180 = boosted[2u];
    peak = max(_e176, max(_e178, _e180));
    let _e183 = peak;
    if (_e183 > 1f) {
        let _e185 = peak;
        let _e186 = boosted;
        boosted = (_e186 / vec3(_e185));
    }
    let _e189 = boosted;
    return _e189;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e171 = (*c_1);
    (*c_1) = max(_e171, vec3<f32>(0f, 0f, 0f));
    let _e173 = (*c_1);
    cutoff = (_e173 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e175 = (*c_1);
    lo = (_e175 / vec3(12.92f));
    let _e178 = (*c_1);
    hi = pow(((_e178 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e183 = hi;
    let _e184 = lo;
    let _e185 = cutoff;
    return mix(_e183, _e184, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e185));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e173 = (*role);
    let _e175 = (*role);
    let _e180 = unnamed.packed_indices[(_e173 / 4u)][(_e175 % 4u)];
    let _e183 = (*role);
    let _e185 = (*role);
    let _e190 = unnamed.packed_indices[(_e183 / 4u)][(_e185 % 4u)];
    let _e195 = (*uv);
    let _e196 = textureSample(wired_bindless_images[(_e180 & 4095u)], wired_bindless_samplers[((_e190 >> bitcast<u32>(12i)) & 255u)], _e195);
    c_2 = _e196;
    let _e197 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e197))) == 0i) {
        let _e202 = c_2;
        param = _e202.xyz;
        let _e204 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e204.x;
        c_2[1u] = _e204.y;
        c_2[2u] = _e204.z;
    }
    let _e211 = (*slot);
    if (lightmap_slot == (_e211 + 1i)) {
        let _e214 = c_2;
        param_1 = _e214.xyz;
        let _e216 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e216.x;
        c_2[1u] = _e216.y;
        c_2[2u] = _e216.z;
    }
    let _e223 = c_2;
    return _e223;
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

    let _e235 = (*lower);
    lo_1 = _e235.xyz;
    let _e237 = (*upper);
    hi_1 = _e237.xyz;
    let _e239 = (*ray);
    let _e242 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e239)) / max(abs(_e242), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e246 = lo_1;
    let _e247 = (*eye);
    let _e249 = inv;
    a = ((_e246 - _e247) * _e249);
    let _e251 = hi_1;
    let _e252 = (*eye);
    let _e254 = inv;
    b = ((_e251 - _e252) * _e254);
    let _e256 = a;
    let _e257 = b;
    nearT = min(_e256, _e257);
    let _e259 = a;
    let _e260 = b;
    farT = max(_e259, _e260);
    let _e263 = nearT[0u];
    let _e265 = nearT[1u];
    let _e267 = nearT[2u];
    enter = max(0f, max(_e263, max(_e265, _e267)));
    let _e272 = farT[0u];
    let _e274 = farT[1u];
    let _e276 = farT[2u];
    leave = min(1f, min(_e272, min(_e274, _e276)));
    let _e280 = leave;
    let _e281 = enter;
    if (_e280 <= _e281) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e284 = (*lower)[3u];
    let _e286 = scale;
    p = floor((vec4(_e284) / _e286));
    let _e290 = (*upper)[3u];
    let _e292 = scale;
    q = floor((vec4(_e290) / _e292));
    let _e295 = p;
    let _e296 = p;
    p = ((_e295 - (floor((_e296 / vec4(64f))) * 64f)) / vec4(63f));
    let _e304 = q;
    let _e305 = q;
    q = ((_e304 - (floor((_e305 / vec4(64f))) * 64f)) / vec4(63f));
    let _e313 = hi_1;
    let _e314 = lo_1;
    extent = ((_e313 - _e314) + vec3<f32>(0f, 0f, 128f));
    let _e317 = lo_1;
    let _e318 = p;
    let _e320 = extent;
    lightA = (_e317 + (_e318.xyz * _e320));
    let _e323 = lo_1;
    let _e324 = q;
    let _e326 = extent;
    lightB = (_e323 + (_e324.xyz * _e326));
    let _e330 = hi_1[2u];
    let _e332 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e330 - _e332) * 0.4f)));
    let _e337 = (*ray);
    distanceToSurface = max(length(_e337), 0.0001f);
    let _e340 = (*ray);
    let _e341 = distanceToSurface;
    direction = (_e340 / vec3(_e341));
    let _e344 = leave;
    let _e345 = enter;
    strideT = ((_e344 - _e345) * 0.25f);
    let _e348 = distanceToSurface;
    let _e349 = strideT;
    let _e351 = (*extinction);
    stepStops = ((_e348 * _e349) * _e351);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e353 = lo_1;
    let _e354 = (*lamp);
    let _e357 = (*lamp)[3u];
    gridLo = max(_e353, (_e354.xyz - vec3(_e357)));
    let _e361 = hi_1;
    let _e362 = (*lamp);
    let _e365 = (*lamp)[3u];
    gridHi = min(_e361, (_e362.xyz + vec3(_e365)));
    let _e369 = gridHi;
    let _e370 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e369 - _e370), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e374 = i;
        if (_e374 < 4i) {
            let _e376 = (*eye);
            let _e377 = (*ray);
            let _e378 = enter;
            let _e379 = i;
            let _e382 = strideT;
            pos = (_e376 + (_e377 * (_e378 + ((f32(_e379) + 0.5f) * _e382))));
            let _e388 = hi_1[2u];
            let _e390 = pos[2u];
            height = max((_e388 - _e390), 0f);
            let _e393 = pos;
            fold = sin(dot(_e393, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e396 = fold;
            let _e397 = pos;
            let _e399 = fold;
            strata = (_e396 * sin((dot(_e397, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e399)));
            let _e403 = height;
            let _e404 = strata;
            layer = max(0f, (_e403 * (1f + (0.32f * _e404))));
            let _e409 = edge;
            let _e410 = layer;
            let _e412 = height;
            let _e418 = strata;
            density = ((smoothstep(0f, _e409, _e410) * (0.78f + (0.42f * min((_e412 / 64f), 1f)))) * (1f + (0.22f * _e418)));
            let _e422 = transmission;
            let _e423 = stepStops;
            let _e425 = density;
            nextT = (_e422 * exp2((-(_e423) * _e425)));
            let _e429 = lightA;
            let _e430 = pos;
            da = (_e429 - _e430);
            let _e432 = lightB;
            let _e433 = pos;
            db = (_e432 - _e433);
            let _e435 = da;
            let _e436 = da;
            fallA = (16384f / (16384f + dot(_e435, _e436)));
            let _e440 = db;
            let _e441 = db;
            fallB = (16384f / (16384f + dot(_e440, _e441)));
            let _e446 = p[3u];
            let _e447 = fallA;
            let _e449 = direction;
            let _e450 = da;
            let _e453 = fallA;
            let _e460 = q[3u];
            let _e461 = fallB;
            let _e463 = direction;
            let _e464 = db;
            let _e467 = fallB;
            direct = (((_e446 * _e447) * (1f + (((0.65f * dot(_e449, _e450)) * sqrt(_e453)) / 128f))) + ((_e460 * _e461) * (1f + (((0.65f * dot(_e463, _e464)) * sqrt(_e467)) / 128f))));
            let _e475 = p[3u];
            let _e477 = q[3u];
            let _e481 = direct;
            source = ((1f - (0.12f * max(_e475, _e477))) + (1.1f * _e481));
            let _e484 = transmission;
            let _e485 = nextT;
            let _e487 = source;
            let _e489 = scatter;
            scatter = (_e489 + ((_e484 - _e485) * _e487));
            let _e491 = (*lamp);
            let _e493 = pos;
            toLamp = (_e491.xyz - _e493);
            let _e495 = toLamp;
            let _e496 = toLamp;
            d2_ = dot(_e495, _e496);
            let _e499 = (*lamp)[3u];
            let _e500 = (_e499 > 0f);
            phi_687_ = _e500;
            if _e500 {
                let _e501 = d2_;
                let _e503 = (*lamp)[3u];
                let _e505 = (*lamp)[3u];
                phi_687_ = (_e501 < (_e503 * _e505));
            }
            let _e509 = phi_687_;
            if _e509 {
                let _e510 = pos;
                let _e511 = gridLo;
                let _e513 = gridScale;
                uv_1 = clamp((((_e510 - _e511) * _e513) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e517 = uv_1;
                cell = min(floor(_e517), vec3<f32>(6f, 6f, 1f));
                let _e520 = uv_1;
                let _e521 = cell;
                w = (_e520 - _e521);
                let _e524 = cell[0u];
                x = i32(_e524);
                let _e526 = x;
                if (_e526 < 4i) {
                    let _e528 = x;
                    let _e531 = (*maskA)[(_e528 & 3i)];
                    local = _e531;
                } else {
                    let _e532 = x;
                    let _e535 = (*maskB)[(_e532 & 3i)];
                    local = _e535;
                }
                let _e536 = local;
                a0_ = _e536;
                let _e537 = x;
                if (_e537 < 3i) {
                    let _e539 = x;
                    let _e543 = (*maskA)[((_e539 + 1i) & 3i)];
                    local_1 = _e543;
                } else {
                    let _e544 = x;
                    let _e548 = (*maskB)[((_e544 + 1i) & 3i)];
                    local_1 = _e548;
                }
                let _e549 = local_1;
                a1_ = _e549;
                let _e550 = a0_;
                let _e551 = a1_;
                let _e552 = a0_;
                let _e553 = a1_;
                let _e556 = cell[1u];
                let _e559 = cell[2u];
                packedBits = ((vec4<f32>(_e550, _e551, _e552, _e553) * exp2((-(_e556) - (8f * _e559)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e565 = packedBits;
                bits = floor(_e565);
                let _e567 = bits;
                shifted = floor((_e567 * 0.5f));
                let _e570 = bits;
                let _e571 = shifted;
                let _e574 = shifted;
                let _e575 = shifted;
                let _e581 = w[1u];
                vis = mix((_e570 - (_e571 * 2f)), (_e574 - (floor((_e575 * 0.5f)) * 2f)), vec4(_e581));
                let _e584 = vis;
                let _e586 = vis;
                let _e589 = w[0u];
                slices = mix(_e584.xz, _e586.yw, vec2(_e589));
                let _e593 = slices[0u];
                let _e595 = slices[1u];
                let _e597 = w[2u];
                visibility = mix(_e593, _e595, _e597);
                let _e599 = d2_;
                let _e601 = (*lamp)[3u];
                let _e603 = (*lamp)[3u];
                radial = (1f - (_e599 / (_e601 * _e603)));
                let _e607 = direction;
                let _e608 = toLamp;
                let _e610 = d2_;
                mu = (dot(_e607, _e608) / sqrt((_e610 + 64f)));
                let _e614 = mu;
                denom = (1.2025f - (0.9f * _e614));
                let _e617 = denom;
                let _e618 = denom;
                phase = (0.7975f / (_e617 * sqrt(_e618)));
                let _e622 = transmission;
                let _e623 = nextT;
                let _e625 = visibility;
                let _e627 = radial;
                let _e629 = radial;
                let _e631 = phase;
                let _e633 = shaft;
                shaft = (_e633 + (((((_e622 - _e623) * _e625) * _e627) * _e629) * _e631));
            }
            let _e635 = nextT;
            transmission = _e635;
            continue;
        } else {
            break;
        }
        continuing {
            let _e636 = i;
            i = (_e636 + 1i);
        }
    }
    let _e638 = transmission;
    let _e639 = scatter;
    let _e640 = shaft;
    return vec3<f32>(_e638, _e639, _e640);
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
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var sampledColor1_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var materialAlbedo: vec3<f32>;
    var local_2: vec3<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var upward: f32;
    var snowCoverage: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_18: vec3<f32>;
    var param_19: vec3<f32>;
    var param_20: vec2<f32>;
    var param_21: f32;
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
    var param_22: f32;
    var param_23: vec3<f32>;
    var param_24: f32;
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
    var phi_1255_: bool;
    var phi_1357_: bool;

    let _e239 = unnamed.fogEyeT[3u];
    if (_e239 > 0f) {
        let _e241 = fog_tex_coord_1;
        let _e243 = unnamed.fogEyeT;
        let _e247 = unnamed.fogEyeT;
        param_2 = _e247.xyz;
        param_3 = (_e241 - _e243.xyz);
        let _e250 = unnamed.fogDistanceVector;
        param_4 = _e250;
        let _e252 = unnamed.fogDepthVector;
        param_5 = _e252;
        let _e255 = unnamed.fogEyeT[3u];
        param_6 = _e255;
        let _e257 = unnamed.fogLamp;
        param_7 = _e257;
        let _e259 = unnamed.fogMaskA;
        param_8 = _e259;
        let _e261 = unnamed.fogMaskB;
        param_9 = _e261;
        let _e262 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e262;
        let _e264 = transfer[0u];
        opacity = (1f - _e264);
        let _e267 = unnamed.fogColor;
        let _e270 = transfer[1u];
        let _e273 = unnamed.fogRgb;
        let _e276 = transfer[2u];
        let _e279 = opacity;
        let _e282 = (((_e267.xyz * _e270) + (_e273.xyz * _e276)) / vec3(max(_e279, 0.000001f)));
        let _e283 = opacity;
        let _e286 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e282.x, _e282.y, _e282.z, (_e283 * _e286));
    } else {
        let _e295 = unnamed.packed_indices[0i][3u];
        let _e301 = unnamed.packed_indices[0i][3u];
        let _e306 = fog_tex_coord_1;
        let _e308 = textureSample(wired_bindless_images[(_e295 & 4095u)], wired_bindless_samplers[((_e301 >> bitcast<u32>(12i)) & 255u)], _e306.xy);
        let _e310 = unnamed.fogColor;
        fog = (_e308 * _e310);
    }
    let _e312 = frag_color0In_1;
    param_10 = _e312.xyz;
    let _e314 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e316 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e314.x, _e314.y, _e314.z, _e316);
    let _e321 = frag_color1In_1;
    param_11 = _e321.xyz;
    let _e323 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e325 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e323.x, _e323.y, _e323.z, _e325);
    param_12 = 0u;
    let _e330 = frag_tex_coord0_1;
    param_13 = _e330;
    param_14 = 0i;
    let _e331 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e331;
    param_15 = 1u;
    let _e332 = frag_tex_coord1_1;
    param_16 = _e332;
    param_17 = 1i;
    let _e333 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor1_ = _e333;
    if override_type_3_ {
        let _e334 = sampledColor1_;
        local_2 = _e334.xyz;
    } else {
        let _e336 = sampledColor0_;
        local_2 = _e336.xyz;
    }
    let _e338 = local_2;
    materialAlbedo = _e338;
    let _e339 = sampledColor0_;
    let _e340 = frag_color0_;
    color0_ = (_e339 * _e340);
    if override_type_3_3 {
        let _e342 = sampledColor1_;
        let _e343 = frag_color1_;
        color1_ = (_e342 * _e343);
        let _e345 = color0_;
        let _e347 = color1_;
        let _e349 = (_e345.xyz + _e347.xyz);
        let _e351 = color0_[3u];
        let _e353 = color1_[3u];
        base = vec4<f32>(_e349.x, _e349.y, _e349.z, (_e351 * _e353));
    } else {
        if override_type_3_4 {
            let _e359 = sampledColor1_;
            let _e360 = frag_color1_;
            color1_1 = (_e359 * _e360);
            let _e363 = color0_[3u];
            let _e364 = color0_;
            color0_ = (_e364 * _e363);
            let _e367 = color1_1[3u];
            let _e368 = color1_1;
            color1_1 = (_e368 * _e367);
            let _e370 = color0_;
            let _e372 = color1_1;
            let _e374 = (_e370.xyz + _e372.xyz);
            let _e376 = color0_[3u];
            let _e378 = color1_1[3u];
            base = vec4<f32>(_e374.x, _e374.y, _e374.z, (_e376 * _e378));
        } else {
            if override_type_3_5 {
                let _e384 = sampledColor1_;
                let _e385 = frag_color1_;
                color1_2 = (_e384 * _e385);
                let _e388 = color0_[3u];
                let _e390 = color0_;
                color0_ = (_e390 * (1f - _e388));
                let _e393 = color1_2[3u];
                let _e395 = color1_2;
                color1_2 = (_e395 * (1f - _e393));
                let _e397 = color0_;
                let _e399 = color1_2;
                let _e401 = (_e397.xyz + _e399.xyz);
                let _e403 = color0_[3u];
                let _e405 = color1_2[3u];
                base = vec4<f32>(_e401.x, _e401.y, _e401.z, (_e403 * _e405));
            } else {
                if override_type_3_6 {
                    let _e411 = sampledColor1_;
                    let _e412 = frag_color1_;
                    color1_3 = (_e411 * _e412);
                    let _e414 = color0_;
                    let _e415 = color1_3;
                    let _e417 = color1_3[3u];
                    base = mix(_e414, _e415, vec4(_e417));
                } else {
                    if override_type_3_7 {
                        let _e420 = sampledColor1_;
                        let _e421 = frag_color1_;
                        color1_4 = (_e420 * _e421);
                        let _e423 = color1_4;
                        let _e424 = color0_;
                        let _e426 = color1_4[3u];
                        base = mix(_e423, _e424, vec4(_e426));
                    } else {
                        if override_type_3_8 {
                            let _e429 = sampledColor1_;
                            let _e430 = frag_color1_;
                            color1_5 = (_e429 * _e430);
                            let _e432 = color1_5;
                            let _e434 = color1_5[3u];
                            let _e437 = color0_;
                            base = ((_e432 + vec4(_e434)) * _e437);
                        } else {
                            let _e439 = sampledColor1_;
                            let _e440 = frag_color1_;
                            color1_6 = (_e439 * _e440);
                            let _e442 = color0_;
                            let _e444 = color1_6;
                            let _e446 = (_e442.xyz * _e444.xyz);
                            base[0u] = _e446.x;
                            base[1u] = _e446.y;
                            base[2u] = _e446.z;
                            let _e454 = color0_[3u];
                            let _e456 = color1_6[3u];
                            base[3u] = (_e454 * _e456);
                        }
                    }
                }
            }
        }
    }
    phi_1255_ = override_type_3_9;
    if override_type_3_9 {
        let _e460 = unnamed.worldLightParams;
        phi_1255_ = any((_e460.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e465 = phi_1255_;
    if _e465 {
        let _e468 = unnamed.worldLightParams[1u];
        wetness = clamp(_e468, 0f, 1f);
        let _e472 = unnamed.worldLightParams[2u];
        frost = clamp(_e472, 0f, 1f);
        let _e474 = base;
        luminance = dot(_e474.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e477 = wetness;
        let _e479 = base;
        let _e481 = (_e479.xyz * mix(1f, 0.82f, _e477));
        base[0u] = _e481.x;
        base[1u] = _e481.y;
        base[2u] = _e481.z;
        let _e488 = base;
        let _e490 = luminance;
        let _e492 = luminance;
        let _e494 = luminance;
        let _e496 = frost;
        let _e499 = mix(_e488.xyz, vec3<f32>((_e490 * 0.88f), (_e492 * 0.94f), _e494), vec3((_e496 * 0.55f)));
        base[0u] = _e499.x;
        base[1u] = _e499.y;
        base[2u] = _e499.z;
        let _e506 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e506).z);
        let _e512 = unnamed.worldLightParams[3u];
        let _e514 = upward;
        snowCoverage = (clamp(_e512, 0f, 1f) * _e514);
        let _e516 = base;
        let _e518 = snowCoverage;
        let _e521 = mix(_e516.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e518 * 0.82f)));
        base[0u] = _e521.x;
        base[1u] = _e521.y;
        base[2u] = _e521.z;
    }
    let _e530 = unnamed.materialFactors[0u];
    if (_e530 >= 0f) {
        let _e533 = unnamed.materialBaseColor;
        let _e534 = base;
        base = (_e534 * _e533);
    }
    let _e539 = unnamed.packed_indices[2i][3u];
    let _e541 = ((_e539 != 0u) && override_type_3_10);
    phi_1357_ = _e541;
    if _e541 {
        let _e542 = textureDimensions(gtaoMap, 0i);
        phi_1357_ = (vec2<i32>(_e542).x > 8i);
    }
    let _e547 = phi_1357_;
    if _e547 {
        let _e548 = sampledColor0_;
        tint_1 = _e548.xyz;
        if override_type_3_11 {
            let _e550 = sampledColor1_;
            tint_1 = _e550.xyz;
        }
        let _e552 = sampledColor0_;
        baked_1 = _e552.xyz;
        if override_type_3_12 {
            let _e554 = sampledColor1_;
            baked_1 = _e554.xyz;
        }
        let _e556 = gl_FragCoord_1;
        let _e559 = textureLoad(gtaoMap, vec2<i32>(_e556.xy), 0i);
        let _e560 = tint_1;
        param_18 = _e560;
        let _e561 = baked_1;
        param_19 = _e561;
        param_20 = _e559.xy;
        let _e564 = gl_FragCoord_1[3u];
        param_21 = _e564;
        let _e565 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_18), (&param_19), (&param_20), (&param_21));
        let _e566 = base;
        let _e568 = (_e566.xyz * _e565);
        base[0u] = _e568.x;
        base[1u] = _e568.y;
        base[2u] = _e568.z;
    }
    let _e575 = color0_;
    let _e578 = unnamed.emissionRadiance;
    let _e581 = base;
    let _e583 = (_e581.xyz + (_e575.xyz * _e578.xyz));
    base[0u] = _e583.x;
    base[1u] = _e583.y;
    base[2u] = _e583.z;
    if override_type_3_13 {
        if override_type_3_14 {
            let _e593 = unnamed.packed_indices[2i][0u];
            let _e599 = unnamed.packed_indices[2i][0u];
            let _e604 = frag_tex_coord0_1;
            let _e605 = textureSample(wired_bindless_images[(_e593 & 4095u)], wired_bindless_samplers[((_e599 >> bitcast<u32>(12i)) & 255u)], _e604);
            local_3 = _e605.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e607 = local_3;
        orm = _e607;
        let _e609 = orm[0u];
        let _e612 = unnamed.materialFactors[2u];
        ao = mix(1f, _e609, clamp(_e612, 0f, 1f));
        let _e616 = orm[1u];
        let _e619 = unnamed.materialFactors[1u];
        let _e623 = unnamed.worldLightParams[1u];
        let _e628 = unnamed.worldLightParams[2u];
        let _e633 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e616 * _e619) - (0.35f * _e623)) + (0.3f * _e628)) + (0.4f * _e633)), 0.04f, 1f);
        let _e638 = orm[2u];
        let _e641 = unnamed.materialFactors[0u];
        metalness = clamp((_e638 * _e641), 0f, 1f);
        let _e644 = ibl_N_1;
        ibl_n = normalize(_e644);
        let _e646 = ibl_V_1;
        ibl_v = normalize(_e646);
        let _e648 = materialAlbedo;
        let _e650 = unnamed.materialBaseColor;
        let _e653 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e648 * _e650.xyz), vec3(_e653));
        let _e656 = ibl_n;
        let _e657 = ibl_v;
        NdotV = max(dot(_e656, _e657), 0f);
        let _e660 = NdotV;
        param_22 = _e660;
        let _e661 = F0_1;
        param_23 = _e661;
        let _e662 = roughness_1;
        param_24 = _e662;
        let _e663 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_22), (&param_23), (&param_24));
        F_amb = _e663;
        let _e664 = ibl_v;
        let _e666 = ibl_n;
        R = reflect(-(_e664), _e666);
        let _e670 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e670, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e672 = environmentBlend;
        if (_e672 < 1f) {
            let _e674 = R;
            let _e675 = roughness_1;
            let _e676 = textureNumLevels(previousRadianceCube);
            let _e681 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e674, (_e675 * f32((i32(_e676) - 1i))));
            previousPrefiltered = _e681.xyz;
        }
        let _e683 = previousPrefiltered;
        prefiltered = _e683;
        let _e684 = environmentBlend;
        if (_e684 > 0f) {
            let _e686 = R;
            let _e687 = roughness_1;
            let _e688 = textureNumLevels(radianceCube);
            let _e693 = textureSampleLevel(radianceCube, radianceCube_sampler, _e686, (_e687 * f32((i32(_e688) - 1i))));
            currentPrefiltered = _e693.xyz;
            let _e695 = environmentBlend;
            if (_e695 == 1f) {
                let _e697 = currentPrefiltered;
                local_4 = _e697;
            } else {
                let _e698 = previousPrefiltered;
                let _e699 = currentPrefiltered;
                let _e700 = environmentBlend;
                local_4 = mix(_e698, _e699, vec3(_e700));
            }
            let _e703 = local_4;
            prefiltered = _e703;
        }
        let _e704 = NdotV;
        let _e705 = roughness_1;
        let _e707 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e704, _e705), 0f);
        envBRDF = _e707.xy;
        let _e709 = prefiltered;
        let _e710 = F_amb;
        let _e712 = envBRDF[0u];
        let _e715 = envBRDF[1u];
        let _e719 = ao;
        specularIBL = ((_e709 * ((_e710 * _e712) + vec3(_e715))) * _e719);
        let _e721 = gl_FragCoord_1;
        let _e723 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e721.xy / vec2<f32>(vec2<i32>(_e723)));
        let _e730 = unnamed.packed_indices[2i][3u];
        if (_e730 != 0u) {
            let _e732 = gtaoUV;
            let _e733 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e732, 0f);
            local_5 = _e733.x;
        } else {
            local_5 = 1f;
        }
        let _e735 = local_5;
        gtao_vis = _e735;
        let _e736 = gtao_vis;
        let _e737 = specularIBL;
        specularIBL = (_e737 * _e736);
        let _e739 = specularIBL;
        let _e740 = base;
        let _e742 = (_e740.xyz + _e739);
        base[0u] = _e742.x;
        base[1u] = _e742.y;
        base[2u] = _e742.z;
    }
    let _e749 = wired_advanced_fog_enabled_u0028_();
    if _e749 {
        let _e750 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e750;
        if override_type_3_15 {
            let _e751 = fogAmount;
            let _e753 = base;
            let _e755 = (_e753.xyz * (1f - _e751));
            base[0u] = _e755.x;
            base[1u] = _e755.y;
            base[2u] = _e755.z;
        } else {
            if override_type_3_16 {
                let _e762 = fogAmount;
                let _e764 = base;
                base = (_e764 * (1f - _e762));
            } else {
                if override_type_3_17 {
                    let _e766 = fogAmount;
                    let _e769 = base[3u];
                    base[3u] = (_e769 * (1f - _e766));
                } else {
                    let _e772 = base;
                    let _e775 = unnamed.advancedFogColorDensity;
                    let _e777 = fogAmount;
                    let _e779 = mix(_e772.xyz, _e775.xyz, vec3(_e777));
                    base[0u] = _e779.x;
                    base[1u] = _e779.y;
                    base[2u] = _e779.z;
                }
            }
        }
    } else {
        if override_type_3_18 {
            let _e786 = base;
            let _e789 = fog[3u];
            let _e791 = (_e786.xyz * (1f - _e789));
            base[0u] = _e791.x;
            base[1u] = _e791.y;
            base[2u] = _e791.z;
        } else {
            if override_type_3_19 {
                let _e798 = base;
                let _e800 = fog[3u];
                base = (_e798 * (1f - _e800));
            } else {
                if override_type_3_20 {
                    let _e804 = base[3u];
                    let _e806 = fog[3u];
                    base[3u] = (_e804 * (1f - _e806));
                } else {
                    let _e810 = base;
                    let _e811 = fog;
                    let _e813 = fog[3u];
                    base = mix(_e810, _e811, vec4(_e813));
                }
            }
        }
    }
    if override_type_3_21 {
        let _e817 = base[3u];
        if (_e817 == 0f) {
            discard;
        }
    } else {
        if override_type_3_22 {
            let _e819 = base;
            let _e821 = base;
            if (dot(_e819.xyz, _e821.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e825 = base;
    out_color = _e825;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e17 = out_color;
    return _e17;
}
