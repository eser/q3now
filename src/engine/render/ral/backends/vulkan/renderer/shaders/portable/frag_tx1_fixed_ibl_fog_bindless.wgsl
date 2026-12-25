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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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

    let _e164 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e164 + 0.5f));
    let _e169 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e171 = fogType;
    let _e174 = fogType;
    return (((_e169 > 0.5f) && (_e171 >= 1i)) && (_e174 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e164 = wired_advanced_fog_enabled_u0028_();
    if !(_e164) {
        return 0f;
    }
    let _e167 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e167, 0.000001f));
    let _e172 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e172 + 0.5f));
    let _e175 = fogType_1;
    if (_e175 == 1i) {
        let _e179 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e179 <= 0f) {
            return 0f;
        }
        let _e181 = viewDepth;
        let _e184 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e181 / _e184), 0f, 1f);
    }
    let _e189 = unnamed.advancedFogColorDensity[3u];
    let _e191 = viewDepth;
    opticalDepth = (max(_e189, 0f) * _e191);
    let _e193 = fogType_1;
    if (_e193 == 2i) {
        let _e195 = opticalDepth;
        return clamp((1f - exp(-(_e195))), 0f, 1f);
    }
    let _e200 = opticalDepth;
    let _e201 = opticalDepth;
    return clamp((1f - exp(-((_e200 * _e201)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e167 = (*cosTheta);
    t = (1f - _e167);
    let _e169 = t;
    let _e170 = t;
    t2_ = (_e169 * _e170);
    let _e172 = (*roughness);
    let _e175 = (*F0_);
    Fmax = max(vec3((1f - _e172)), _e175);
    let _e177 = (*F0_);
    let _e178 = Fmax;
    let _e179 = (*F0_);
    let _e181 = t2_;
    let _e182 = t2_;
    let _e184 = t;
    return (_e177 + ((_e178 - _e179) * ((_e181 * _e182) * _e184)));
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

    let _e174 = (*hist)[1u];
    let _e175 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e174 * _e175) - 1f))));
    let _e182 = (*hist)[0u];
    raw = clamp(_e182, 0f, 1f);
    let _e184 = raw;
    let _e185 = raw;
    let _e189 = confidence;
    v = mix(1f, (_e184 * (0.35f + (0.65f * _e185))), _e189);
    let _e191 = (*tint);
    c = clamp(_e191, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e193 = c;
    let _e196 = v;
    let _e198 = c;
    let _e202 = v;
    let _e204 = c;
    let _e208 = v;
    bounce = (((((((((_e193 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e196) - (_e198 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e202) + (_e204 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e208);
    let _e210 = (*baked);
    light = dot(_e210, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e212 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e212)));
    let _e216 = weight;
    let _e218 = v;
    let _e220 = v;
    gain = (1f - (((0.72f * _e216) * _e218) * (1f - _e220)));
    let _e224 = gain;
    let _e225 = bounce;
    let _e226 = v;
    let _e229 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e225, vec3(_e226), vec3<f32>(1f, 1f, 1f)), vec3(_e229)) * _e224);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e164 = (*rgb);
    let _e167 = unnamed.worldLightParams[0u];
    boosted = (_e164 * _e167);
    let _e170 = boosted[0u];
    let _e172 = boosted[1u];
    let _e174 = boosted[2u];
    peak = max(_e170, max(_e172, _e174));
    let _e177 = peak;
    if (_e177 > 1f) {
        let _e179 = peak;
        let _e180 = boosted;
        boosted = (_e180 / vec3(_e179));
    }
    let _e183 = boosted;
    return _e183;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e165 = (*c_1);
    (*c_1) = max(_e165, vec3<f32>(0f, 0f, 0f));
    let _e167 = (*c_1);
    cutoff = (_e167 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e169 = (*c_1);
    lo = (_e169 / vec3(12.92f));
    let _e172 = (*c_1);
    hi = pow(((_e172 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e177 = hi;
    let _e178 = lo;
    let _e179 = cutoff;
    return mix(_e177, _e178, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e179));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e167 = (*role);
    let _e169 = (*role);
    let _e174 = unnamed.packed_indices[(_e167 / 4u)][(_e169 % 4u)];
    let _e177 = (*role);
    let _e179 = (*role);
    let _e184 = unnamed.packed_indices[(_e177 / 4u)][(_e179 % 4u)];
    let _e189 = (*uv);
    let _e190 = textureSample(wired_bindless_images[(_e174 & 4095u)], wired_bindless_samplers[((_e184 >> bitcast<u32>(12i)) & 255u)], _e189);
    c_2 = _e190;
    let _e191 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e191))) == 0i) {
        let _e196 = c_2;
        param = _e196.xyz;
        let _e198 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e198.x;
        c_2[1u] = _e198.y;
        c_2[2u] = _e198.z;
    }
    let _e205 = (*slot);
    if (lightmap_slot == (_e205 + 1i)) {
        let _e208 = c_2;
        param_1 = _e208.xyz;
        let _e210 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e210.x;
        c_2[1u] = _e210.y;
        c_2[2u] = _e210.z;
    }
    let _e217 = c_2;
    return _e217;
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

    let _e229 = (*lower);
    lo_1 = _e229.xyz;
    let _e231 = (*upper);
    hi_1 = _e231.xyz;
    let _e233 = (*ray);
    let _e236 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e233)) / max(abs(_e236), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e240 = lo_1;
    let _e241 = (*eye);
    let _e243 = inv;
    a = ((_e240 - _e241) * _e243);
    let _e245 = hi_1;
    let _e246 = (*eye);
    let _e248 = inv;
    b = ((_e245 - _e246) * _e248);
    let _e250 = a;
    let _e251 = b;
    nearT = min(_e250, _e251);
    let _e253 = a;
    let _e254 = b;
    farT = max(_e253, _e254);
    let _e257 = nearT[0u];
    let _e259 = nearT[1u];
    let _e261 = nearT[2u];
    enter = max(0f, max(_e257, max(_e259, _e261)));
    let _e266 = farT[0u];
    let _e268 = farT[1u];
    let _e270 = farT[2u];
    leave = min(1f, min(_e266, min(_e268, _e270)));
    let _e274 = leave;
    let _e275 = enter;
    if (_e274 <= _e275) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e278 = (*lower)[3u];
    let _e280 = scale;
    p = floor((vec4(_e278) / _e280));
    let _e284 = (*upper)[3u];
    let _e286 = scale;
    q = floor((vec4(_e284) / _e286));
    let _e289 = p;
    let _e290 = p;
    p = ((_e289 - (floor((_e290 / vec4(64f))) * 64f)) / vec4(63f));
    let _e298 = q;
    let _e299 = q;
    q = ((_e298 - (floor((_e299 / vec4(64f))) * 64f)) / vec4(63f));
    let _e307 = hi_1;
    let _e308 = lo_1;
    extent = ((_e307 - _e308) + vec3<f32>(0f, 0f, 128f));
    let _e311 = lo_1;
    let _e312 = p;
    let _e314 = extent;
    lightA = (_e311 + (_e312.xyz * _e314));
    let _e317 = lo_1;
    let _e318 = q;
    let _e320 = extent;
    lightB = (_e317 + (_e318.xyz * _e320));
    let _e324 = hi_1[2u];
    let _e326 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e324 - _e326) * 0.4f)));
    let _e331 = (*ray);
    distanceToSurface = max(length(_e331), 0.0001f);
    let _e334 = (*ray);
    let _e335 = distanceToSurface;
    direction = (_e334 / vec3(_e335));
    let _e338 = leave;
    let _e339 = enter;
    strideT = ((_e338 - _e339) * 0.25f);
    let _e342 = distanceToSurface;
    let _e343 = strideT;
    let _e345 = (*extinction);
    stepStops = ((_e342 * _e343) * _e345);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e347 = lo_1;
    let _e348 = (*lamp);
    let _e351 = (*lamp)[3u];
    gridLo = max(_e347, (_e348.xyz - vec3(_e351)));
    let _e355 = hi_1;
    let _e356 = (*lamp);
    let _e359 = (*lamp)[3u];
    gridHi = min(_e355, (_e356.xyz + vec3(_e359)));
    let _e363 = gridHi;
    let _e364 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e363 - _e364), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e368 = i;
        if (_e368 < 4i) {
            let _e370 = (*eye);
            let _e371 = (*ray);
            let _e372 = enter;
            let _e373 = i;
            let _e376 = strideT;
            pos = (_e370 + (_e371 * (_e372 + ((f32(_e373) + 0.5f) * _e376))));
            let _e382 = hi_1[2u];
            let _e384 = pos[2u];
            height = max((_e382 - _e384), 0f);
            let _e387 = pos;
            fold = sin(dot(_e387, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e390 = fold;
            let _e391 = pos;
            let _e393 = fold;
            strata = (_e390 * sin((dot(_e391, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e393)));
            let _e397 = height;
            let _e398 = strata;
            layer = max(0f, (_e397 * (1f + (0.32f * _e398))));
            let _e403 = edge;
            let _e404 = layer;
            let _e406 = height;
            let _e412 = strata;
            density = ((smoothstep(0f, _e403, _e404) * (0.78f + (0.42f * min((_e406 / 64f), 1f)))) * (1f + (0.22f * _e412)));
            let _e416 = transmission;
            let _e417 = stepStops;
            let _e419 = density;
            nextT = (_e416 * exp2((-(_e417) * _e419)));
            let _e423 = lightA;
            let _e424 = pos;
            da = (_e423 - _e424);
            let _e426 = lightB;
            let _e427 = pos;
            db = (_e426 - _e427);
            let _e429 = da;
            let _e430 = da;
            fallA = (16384f / (16384f + dot(_e429, _e430)));
            let _e434 = db;
            let _e435 = db;
            fallB = (16384f / (16384f + dot(_e434, _e435)));
            let _e440 = p[3u];
            let _e441 = fallA;
            let _e443 = direction;
            let _e444 = da;
            let _e447 = fallA;
            let _e454 = q[3u];
            let _e455 = fallB;
            let _e457 = direction;
            let _e458 = db;
            let _e461 = fallB;
            direct = (((_e440 * _e441) * (1f + (((0.65f * dot(_e443, _e444)) * sqrt(_e447)) / 128f))) + ((_e454 * _e455) * (1f + (((0.65f * dot(_e457, _e458)) * sqrt(_e461)) / 128f))));
            let _e469 = p[3u];
            let _e471 = q[3u];
            let _e475 = direct;
            source = ((1f - (0.12f * max(_e469, _e471))) + (1.1f * _e475));
            let _e478 = transmission;
            let _e479 = nextT;
            let _e481 = source;
            let _e483 = scatter;
            scatter = (_e483 + ((_e478 - _e479) * _e481));
            let _e485 = (*lamp);
            let _e487 = pos;
            toLamp = (_e485.xyz - _e487);
            let _e489 = toLamp;
            let _e490 = toLamp;
            d2_ = dot(_e489, _e490);
            let _e493 = (*lamp)[3u];
            let _e494 = (_e493 > 0f);
            phi_687_ = _e494;
            if _e494 {
                let _e495 = d2_;
                let _e497 = (*lamp)[3u];
                let _e499 = (*lamp)[3u];
                phi_687_ = (_e495 < (_e497 * _e499));
            }
            let _e503 = phi_687_;
            if _e503 {
                let _e504 = pos;
                let _e505 = gridLo;
                let _e507 = gridScale;
                uv_1 = clamp((((_e504 - _e505) * _e507) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e511 = uv_1;
                cell = min(floor(_e511), vec3<f32>(6f, 6f, 1f));
                let _e514 = uv_1;
                let _e515 = cell;
                w = (_e514 - _e515);
                let _e518 = cell[0u];
                x = i32(_e518);
                let _e520 = x;
                if (_e520 < 4i) {
                    let _e522 = x;
                    let _e525 = (*maskA)[(_e522 & 3i)];
                    local = _e525;
                } else {
                    let _e526 = x;
                    let _e529 = (*maskB)[(_e526 & 3i)];
                    local = _e529;
                }
                let _e530 = local;
                a0_ = _e530;
                let _e531 = x;
                if (_e531 < 3i) {
                    let _e533 = x;
                    let _e537 = (*maskA)[((_e533 + 1i) & 3i)];
                    local_1 = _e537;
                } else {
                    let _e538 = x;
                    let _e542 = (*maskB)[((_e538 + 1i) & 3i)];
                    local_1 = _e542;
                }
                let _e543 = local_1;
                a1_ = _e543;
                let _e544 = a0_;
                let _e545 = a1_;
                let _e546 = a0_;
                let _e547 = a1_;
                let _e550 = cell[1u];
                let _e553 = cell[2u];
                packedBits = ((vec4<f32>(_e544, _e545, _e546, _e547) * exp2((-(_e550) - (8f * _e553)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e559 = packedBits;
                bits = floor(_e559);
                let _e561 = bits;
                shifted = floor((_e561 * 0.5f));
                let _e564 = bits;
                let _e565 = shifted;
                let _e568 = shifted;
                let _e569 = shifted;
                let _e575 = w[1u];
                vis = mix((_e564 - (_e565 * 2f)), (_e568 - (floor((_e569 * 0.5f)) * 2f)), vec4(_e575));
                let _e578 = vis;
                let _e580 = vis;
                let _e583 = w[0u];
                slices = mix(_e578.xz, _e580.yw, vec2(_e583));
                let _e587 = slices[0u];
                let _e589 = slices[1u];
                let _e591 = w[2u];
                visibility = mix(_e587, _e589, _e591);
                let _e593 = d2_;
                let _e595 = (*lamp)[3u];
                let _e597 = (*lamp)[3u];
                radial = (1f - (_e593 / (_e595 * _e597)));
                let _e601 = direction;
                let _e602 = toLamp;
                let _e604 = d2_;
                mu = (dot(_e601, _e602) / sqrt((_e604 + 64f)));
                let _e608 = mu;
                denom = (1.2025f - (0.9f * _e608));
                let _e611 = denom;
                let _e612 = denom;
                phase = (0.7975f / (_e611 * sqrt(_e612)));
                let _e616 = transmission;
                let _e617 = nextT;
                let _e619 = visibility;
                let _e621 = radial;
                let _e623 = radial;
                let _e625 = phase;
                let _e627 = shaft;
                shaft = (_e627 + (((((_e616 - _e617) * _e619) * _e621) * _e623) * _e625));
            }
            let _e629 = nextT;
            transmission = _e629;
            continue;
        } else {
            break;
        }
        continuing {
            let _e630 = i;
            i = (_e630 + 1i);
        }
    }
    let _e632 = transmission;
    let _e633 = scatter;
    let _e634 = shaft;
    return vec3<f32>(_e632, _e633, _e634);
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
    var materialAlbedo: vec3<f32>;
    var local_2: vec3<f32>;
    var frag_color: vec4<f32>;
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
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec2<f32>;
    var param_19: f32;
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
    var param_20: f32;
    var param_21: vec3<f32>;
    var param_22: f32;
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
    var phi_1151_: bool;
    var phi_1253_: bool;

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
    param_10 = 0u;
    let _e299 = frag_tex_coord0_1;
    param_11 = _e299;
    param_12 = 0i;
    let _e300 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e300;
    param_13 = 1u;
    let _e301 = frag_tex_coord1_1;
    param_14 = _e301;
    param_15 = 1i;
    let _e302 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e302;
    if override_type_3_ {
        let _e303 = sampledColor1_;
        local_2 = _e303.xyz;
    } else {
        let _e305 = sampledColor0_;
        local_2 = _e305.xyz;
    }
    let _e307 = local_2;
    materialAlbedo = _e307;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e312 = sampledColor0_;
    let _e313 = frag_color;
    color0_ = (_e312 * _e313);
    if override_type_3_1 {
        let _e315 = sampledColor1_;
        color1_ = _e315;
        let _e316 = color0_;
        let _e318 = color1_;
        let _e320 = (_e316.xyz + _e318.xyz);
        let _e322 = color0_[3u];
        let _e324 = color1_[3u];
        base = vec4<f32>(_e320.x, _e320.y, _e320.z, (_e322 * _e324));
    } else {
        if override_type_3_2 {
            let _e330 = sampledColor1_;
            let _e331 = frag_color;
            color1_1 = (_e330 * _e331);
            let _e333 = color0_;
            let _e335 = color1_1;
            let _e337 = (_e333.xyz + _e335.xyz);
            let _e339 = color0_[3u];
            let _e341 = color1_1[3u];
            base = vec4<f32>(_e337.x, _e337.y, _e337.z, (_e339 * _e341));
        } else {
            let _e347 = sampledColor1_;
            let _e348 = frag_color;
            color1_2 = (_e347 * _e348);
            let _e350 = color0_;
            let _e352 = color1_2;
            let _e354 = (_e350.xyz * _e352.xyz);
            base[0u] = _e354.x;
            base[1u] = _e354.y;
            base[2u] = _e354.z;
            let _e362 = color0_[3u];
            let _e364 = color1_2[3u];
            base[3u] = (_e362 * _e364);
        }
    }
    phi_1151_ = override_type_3_3;
    if override_type_3_3 {
        let _e368 = unnamed.worldLightParams;
        phi_1151_ = any((_e368.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e373 = phi_1151_;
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
        let _e414 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e414).z);
        let _e420 = unnamed.worldLightParams[3u];
        let _e422 = upward;
        snowCoverage = (clamp(_e420, 0f, 1f) * _e422);
        let _e424 = base;
        let _e426 = snowCoverage;
        let _e429 = mix(_e424.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e426 * 0.82f)));
        base[0u] = _e429.x;
        base[1u] = _e429.y;
        base[2u] = _e429.z;
    }
    let _e438 = unnamed.materialFactors[0u];
    if (_e438 >= 0f) {
        let _e441 = unnamed.materialBaseColor;
        let _e442 = base;
        base = (_e442 * _e441);
    }
    let _e447 = unnamed.packed_indices[2i][3u];
    let _e449 = ((_e447 != 0u) && override_type_3_4);
    phi_1253_ = _e449;
    if _e449 {
        let _e450 = textureDimensions(gtaoMap, 0i);
        phi_1253_ = (vec2<i32>(_e450).x > 8i);
    }
    let _e455 = phi_1253_;
    if _e455 {
        let _e456 = sampledColor0_;
        tint_1 = _e456.xyz;
        if override_type_3_5 {
            let _e458 = sampledColor1_;
            tint_1 = _e458.xyz;
        }
        let _e460 = sampledColor0_;
        baked_1 = _e460.xyz;
        if override_type_3_6 {
            let _e462 = sampledColor1_;
            baked_1 = _e462.xyz;
        }
        let _e464 = gl_FragCoord_1;
        let _e467 = textureLoad(gtaoMap, vec2<i32>(_e464.xy), 0i);
        let _e468 = tint_1;
        param_16 = _e468;
        let _e469 = baked_1;
        param_17 = _e469;
        param_18 = _e467.xy;
        let _e472 = gl_FragCoord_1[3u];
        param_19 = _e472;
        let _e473 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19));
        let _e474 = base;
        let _e476 = (_e474.xyz * _e473);
        base[0u] = _e476.x;
        base[1u] = _e476.y;
        base[2u] = _e476.z;
    }
    let _e483 = color0_;
    let _e486 = unnamed.emissionRadiance;
    let _e489 = base;
    let _e491 = (_e489.xyz + (_e483.xyz * _e486.xyz));
    base[0u] = _e491.x;
    base[1u] = _e491.y;
    base[2u] = _e491.z;
    if override_type_3_7 {
        if override_type_3_8 {
            let _e501 = unnamed.packed_indices[2i][0u];
            let _e507 = unnamed.packed_indices[2i][0u];
            let _e512 = frag_tex_coord0_1;
            let _e513 = textureSample(wired_bindless_images[(_e501 & 4095u)], wired_bindless_samplers[((_e507 >> bitcast<u32>(12i)) & 255u)], _e512);
            local_3 = _e513.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e515 = local_3;
        orm = _e515;
        let _e517 = orm[0u];
        let _e520 = unnamed.materialFactors[2u];
        ao = mix(1f, _e517, clamp(_e520, 0f, 1f));
        let _e524 = orm[1u];
        let _e527 = unnamed.materialFactors[1u];
        let _e531 = unnamed.worldLightParams[1u];
        let _e536 = unnamed.worldLightParams[2u];
        let _e541 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e524 * _e527) - (0.35f * _e531)) + (0.3f * _e536)) + (0.4f * _e541)), 0.04f, 1f);
        let _e546 = orm[2u];
        let _e549 = unnamed.materialFactors[0u];
        metalness = clamp((_e546 * _e549), 0f, 1f);
        let _e552 = ibl_N_1;
        ibl_n = normalize(_e552);
        let _e554 = ibl_V_1;
        ibl_v = normalize(_e554);
        let _e556 = materialAlbedo;
        let _e558 = unnamed.materialBaseColor;
        let _e561 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e556 * _e558.xyz), vec3(_e561));
        let _e564 = ibl_n;
        let _e565 = ibl_v;
        NdotV = max(dot(_e564, _e565), 0f);
        let _e568 = NdotV;
        param_20 = _e568;
        let _e569 = F0_1;
        param_21 = _e569;
        let _e570 = roughness_1;
        param_22 = _e570;
        let _e571 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_20), (&param_21), (&param_22));
        F_amb = _e571;
        let _e572 = ibl_v;
        let _e574 = ibl_n;
        R = reflect(-(_e572), _e574);
        let _e578 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e578, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e580 = environmentBlend;
        if (_e580 < 1f) {
            let _e582 = R;
            let _e583 = roughness_1;
            let _e584 = textureNumLevels(previousRadianceCube);
            let _e589 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e582, (_e583 * f32((i32(_e584) - 1i))));
            previousPrefiltered = _e589.xyz;
        }
        let _e591 = previousPrefiltered;
        prefiltered = _e591;
        let _e592 = environmentBlend;
        if (_e592 > 0f) {
            let _e594 = R;
            let _e595 = roughness_1;
            let _e596 = textureNumLevels(radianceCube);
            let _e601 = textureSampleLevel(radianceCube, radianceCube_sampler, _e594, (_e595 * f32((i32(_e596) - 1i))));
            currentPrefiltered = _e601.xyz;
            let _e603 = environmentBlend;
            if (_e603 == 1f) {
                let _e605 = currentPrefiltered;
                local_4 = _e605;
            } else {
                let _e606 = previousPrefiltered;
                let _e607 = currentPrefiltered;
                let _e608 = environmentBlend;
                local_4 = mix(_e606, _e607, vec3(_e608));
            }
            let _e611 = local_4;
            prefiltered = _e611;
        }
        let _e612 = NdotV;
        let _e613 = roughness_1;
        let _e615 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e612, _e613), 0f);
        envBRDF = _e615.xy;
        let _e617 = prefiltered;
        let _e618 = F_amb;
        let _e620 = envBRDF[0u];
        let _e623 = envBRDF[1u];
        let _e627 = ao;
        specularIBL = ((_e617 * ((_e618 * _e620) + vec3(_e623))) * _e627);
        let _e629 = gl_FragCoord_1;
        let _e631 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e629.xy / vec2<f32>(vec2<i32>(_e631)));
        let _e638 = unnamed.packed_indices[2i][3u];
        if (_e638 != 0u) {
            let _e640 = gtaoUV;
            let _e641 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e640, 0f);
            local_5 = _e641.x;
        } else {
            local_5 = 1f;
        }
        let _e643 = local_5;
        gtao_vis = _e643;
        let _e644 = gtao_vis;
        let _e645 = specularIBL;
        specularIBL = (_e645 * _e644);
        let _e647 = specularIBL;
        let _e648 = base;
        let _e650 = (_e648.xyz + _e647);
        base[0u] = _e650.x;
        base[1u] = _e650.y;
        base[2u] = _e650.z;
    }
    let _e657 = wired_advanced_fog_enabled_u0028_();
    if _e657 {
        let _e658 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e658;
        if override_type_3_9 {
            let _e659 = fogAmount;
            let _e661 = base;
            let _e663 = (_e661.xyz * (1f - _e659));
            base[0u] = _e663.x;
            base[1u] = _e663.y;
            base[2u] = _e663.z;
        } else {
            if override_type_3_10 {
                let _e670 = fogAmount;
                let _e672 = base;
                base = (_e672 * (1f - _e670));
            } else {
                if override_type_3_11 {
                    let _e674 = fogAmount;
                    let _e677 = base[3u];
                    base[3u] = (_e677 * (1f - _e674));
                } else {
                    let _e680 = base;
                    let _e683 = unnamed.advancedFogColorDensity;
                    let _e685 = fogAmount;
                    let _e687 = mix(_e680.xyz, _e683.xyz, vec3(_e685));
                    base[0u] = _e687.x;
                    base[1u] = _e687.y;
                    base[2u] = _e687.z;
                }
            }
        }
    } else {
        if override_type_3_12 {
            let _e694 = base;
            let _e697 = fog[3u];
            let _e699 = (_e694.xyz * (1f - _e697));
            base[0u] = _e699.x;
            base[1u] = _e699.y;
            base[2u] = _e699.z;
        } else {
            if override_type_3_13 {
                let _e706 = base;
                let _e708 = fog[3u];
                base = (_e706 * (1f - _e708));
            } else {
                if override_type_3_14 {
                    let _e712 = base[3u];
                    let _e714 = fog[3u];
                    base[3u] = (_e712 * (1f - _e714));
                } else {
                    let _e718 = base;
                    let _e719 = fog;
                    let _e721 = fog[3u];
                    base = mix(_e718, _e719, vec4(_e721));
                }
            }
        }
    }
    if override_type_3_15 {
        let _e725 = base[3u];
        if (_e725 == 0f) {
            discard;
        }
    } else {
        if override_type_3_16 {
            let _e727 = base;
            let _e729 = base;
            if (dot(_e727.xyz, _e729.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e733 = base;
    out_color = _e733;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e13 = out_color;
    return _e13;
}
