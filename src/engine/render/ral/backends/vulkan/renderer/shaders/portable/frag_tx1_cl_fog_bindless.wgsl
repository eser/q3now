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
@id(10) override acff: i32 = 0i;
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
override override_type_3_15: bool = (acff == 1i);
override override_type_3_16: bool = (acff == 2i);
override override_type_3_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_18: bool = (discard_mode == 1i);
override override_type_3_19: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e152 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e152 + 0.5f));
    let _e157 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e159 = fogType;
    let _e162 = fogType;
    return (((_e157 > 0.5f) && (_e159 >= 1i)) && (_e162 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e152 = wired_advanced_fog_enabled_u0028_();
    if !(_e152) {
        return 0f;
    }
    let _e155 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e155, 0.000001f));
    let _e160 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e160 + 0.5f));
    let _e163 = fogType_1;
    if (_e163 == 1i) {
        let _e167 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e167 <= 0f) {
            return 0f;
        }
        let _e169 = viewDepth;
        let _e172 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e169 / _e172), 0f, 1f);
    }
    let _e177 = unnamed.advancedFogColorDensity[3u];
    let _e179 = viewDepth;
    opticalDepth = (max(_e177, 0f) * _e179);
    let _e181 = fogType_1;
    if (_e181 == 2i) {
        let _e183 = opticalDepth;
        return clamp((1f - exp(-(_e183))), 0f, 1f);
    }
    let _e188 = opticalDepth;
    let _e189 = opticalDepth;
    return clamp((1f - exp(-((_e188 * _e189)))), 0f, 1f);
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

    let _e162 = (*hist)[1u];
    let _e163 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e162 * _e163) - 1f))));
    let _e170 = (*hist)[0u];
    raw = clamp(_e170, 0f, 1f);
    let _e172 = raw;
    let _e173 = raw;
    let _e177 = confidence;
    v = mix(1f, (_e172 * (0.35f + (0.65f * _e173))), _e177);
    let _e179 = (*tint);
    c = clamp(_e179, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e181 = c;
    let _e184 = v;
    let _e186 = c;
    let _e190 = v;
    let _e192 = c;
    let _e196 = v;
    bounce = (((((((((_e181 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e184) - (_e186 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e190) + (_e192 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e196);
    let _e198 = (*baked);
    light = dot(_e198, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e200 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e200)));
    let _e204 = weight;
    let _e206 = v;
    let _e208 = v;
    gain = (1f - (((0.72f * _e204) * _e206) * (1f - _e208)));
    let _e212 = gain;
    let _e213 = bounce;
    let _e214 = v;
    let _e217 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e213, vec3(_e214), vec3<f32>(1f, 1f, 1f)), vec3(_e217)) * _e212);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e152 = (*rgb);
    let _e155 = unnamed.worldLightParams[0u];
    boosted = (_e152 * _e155);
    let _e158 = boosted[0u];
    let _e160 = boosted[1u];
    let _e162 = boosted[2u];
    peak = max(_e158, max(_e160, _e162));
    let _e165 = peak;
    if (_e165 > 1f) {
        let _e167 = peak;
        let _e168 = boosted;
        boosted = (_e168 / vec3(_e167));
    }
    let _e171 = boosted;
    return _e171;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e153 = (*c_1);
    (*c_1) = max(_e153, vec3<f32>(0f, 0f, 0f));
    let _e155 = (*c_1);
    cutoff = (_e155 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e157 = (*c_1);
    lo = (_e157 / vec3(12.92f));
    let _e160 = (*c_1);
    hi = pow(((_e160 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e165 = hi;
    let _e166 = lo;
    let _e167 = cutoff;
    return mix(_e165, _e166, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e167));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e155 = (*role);
    let _e157 = (*role);
    let _e162 = unnamed.packed_indices[(_e155 / 4u)][(_e157 % 4u)];
    let _e165 = (*role);
    let _e167 = (*role);
    let _e172 = unnamed.packed_indices[(_e165 / 4u)][(_e167 % 4u)];
    let _e177 = (*uv);
    let _e178 = textureSample(wired_bindless_images[(_e162 & 4095u)], wired_bindless_samplers[((_e172 >> bitcast<u32>(12i)) & 255u)], _e177);
    c_2 = _e178;
    let _e179 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e179))) == 0i) {
        let _e184 = c_2;
        param = _e184.xyz;
        let _e186 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e186.x;
        c_2[1u] = _e186.y;
        c_2[2u] = _e186.z;
    }
    let _e193 = (*slot);
    if (lightmap_slot == (_e193 + 1i)) {
        let _e196 = c_2;
        param_1 = _e196.xyz;
        let _e198 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e198.x;
        c_2[1u] = _e198.y;
        c_2[2u] = _e198.z;
    }
    let _e205 = c_2;
    return _e205;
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

    let _e217 = (*lower);
    lo_1 = _e217.xyz;
    let _e219 = (*upper);
    hi_1 = _e219.xyz;
    let _e221 = (*ray);
    let _e224 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e221)) / max(abs(_e224), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e228 = lo_1;
    let _e229 = (*eye);
    let _e231 = inv;
    a = ((_e228 - _e229) * _e231);
    let _e233 = hi_1;
    let _e234 = (*eye);
    let _e236 = inv;
    b = ((_e233 - _e234) * _e236);
    let _e238 = a;
    let _e239 = b;
    nearT = min(_e238, _e239);
    let _e241 = a;
    let _e242 = b;
    farT = max(_e241, _e242);
    let _e245 = nearT[0u];
    let _e247 = nearT[1u];
    let _e249 = nearT[2u];
    enter = max(0f, max(_e245, max(_e247, _e249)));
    let _e254 = farT[0u];
    let _e256 = farT[1u];
    let _e258 = farT[2u];
    leave = min(1f, min(_e254, min(_e256, _e258)));
    let _e262 = leave;
    let _e263 = enter;
    if (_e262 <= _e263) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e266 = (*lower)[3u];
    let _e268 = scale;
    p = floor((vec4(_e266) / _e268));
    let _e272 = (*upper)[3u];
    let _e274 = scale;
    q = floor((vec4(_e272) / _e274));
    let _e277 = p;
    let _e278 = p;
    p = ((_e277 - (floor((_e278 / vec4(64f))) * 64f)) / vec4(63f));
    let _e286 = q;
    let _e287 = q;
    q = ((_e286 - (floor((_e287 / vec4(64f))) * 64f)) / vec4(63f));
    let _e295 = hi_1;
    let _e296 = lo_1;
    extent = ((_e295 - _e296) + vec3<f32>(0f, 0f, 128f));
    let _e299 = lo_1;
    let _e300 = p;
    let _e302 = extent;
    lightA = (_e299 + (_e300.xyz * _e302));
    let _e305 = lo_1;
    let _e306 = q;
    let _e308 = extent;
    lightB = (_e305 + (_e306.xyz * _e308));
    let _e312 = hi_1[2u];
    let _e314 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e312 - _e314) * 0.4f)));
    let _e319 = (*ray);
    distanceToSurface = max(length(_e319), 0.0001f);
    let _e322 = (*ray);
    let _e323 = distanceToSurface;
    direction = (_e322 / vec3(_e323));
    let _e326 = leave;
    let _e327 = enter;
    strideT = ((_e326 - _e327) * 0.25f);
    let _e330 = distanceToSurface;
    let _e331 = strideT;
    let _e333 = (*extinction);
    stepStops = ((_e330 * _e331) * _e333);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e335 = lo_1;
    let _e336 = (*lamp);
    let _e339 = (*lamp)[3u];
    gridLo = max(_e335, (_e336.xyz - vec3(_e339)));
    let _e343 = hi_1;
    let _e344 = (*lamp);
    let _e347 = (*lamp)[3u];
    gridHi = min(_e343, (_e344.xyz + vec3(_e347)));
    let _e351 = gridHi;
    let _e352 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e351 - _e352), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e356 = i;
        if (_e356 < 4i) {
            let _e358 = (*eye);
            let _e359 = (*ray);
            let _e360 = enter;
            let _e361 = i;
            let _e364 = strideT;
            pos = (_e358 + (_e359 * (_e360 + ((f32(_e361) + 0.5f) * _e364))));
            let _e370 = hi_1[2u];
            let _e372 = pos[2u];
            height = max((_e370 - _e372), 0f);
            let _e375 = pos;
            fold = sin(dot(_e375, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e378 = fold;
            let _e379 = pos;
            let _e381 = fold;
            strata = (_e378 * sin((dot(_e379, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e381)));
            let _e385 = height;
            let _e386 = strata;
            layer = max(0f, (_e385 * (1f + (0.32f * _e386))));
            let _e391 = edge;
            let _e392 = layer;
            let _e394 = height;
            let _e400 = strata;
            density = ((smoothstep(0f, _e391, _e392) * (0.78f + (0.42f * min((_e394 / 64f), 1f)))) * (1f + (0.22f * _e400)));
            let _e404 = transmission;
            let _e405 = stepStops;
            let _e407 = density;
            nextT = (_e404 * exp2((-(_e405) * _e407)));
            let _e411 = lightA;
            let _e412 = pos;
            da = (_e411 - _e412);
            let _e414 = lightB;
            let _e415 = pos;
            db = (_e414 - _e415);
            let _e417 = da;
            let _e418 = da;
            fallA = (16384f / (16384f + dot(_e417, _e418)));
            let _e422 = db;
            let _e423 = db;
            fallB = (16384f / (16384f + dot(_e422, _e423)));
            let _e428 = p[3u];
            let _e429 = fallA;
            let _e431 = direction;
            let _e432 = da;
            let _e435 = fallA;
            let _e442 = q[3u];
            let _e443 = fallB;
            let _e445 = direction;
            let _e446 = db;
            let _e449 = fallB;
            direct = (((_e428 * _e429) * (1f + (((0.65f * dot(_e431, _e432)) * sqrt(_e435)) / 128f))) + ((_e442 * _e443) * (1f + (((0.65f * dot(_e445, _e446)) * sqrt(_e449)) / 128f))));
            let _e457 = p[3u];
            let _e459 = q[3u];
            let _e463 = direct;
            source = ((1f - (0.12f * max(_e457, _e459))) + (1.1f * _e463));
            let _e466 = transmission;
            let _e467 = nextT;
            let _e469 = source;
            let _e471 = scatter;
            scatter = (_e471 + ((_e466 - _e467) * _e469));
            let _e473 = (*lamp);
            let _e475 = pos;
            toLamp = (_e473.xyz - _e475);
            let _e477 = toLamp;
            let _e478 = toLamp;
            d2_ = dot(_e477, _e478);
            let _e481 = (*lamp)[3u];
            let _e482 = (_e481 > 0f);
            phi_655_ = _e482;
            if _e482 {
                let _e483 = d2_;
                let _e485 = (*lamp)[3u];
                let _e487 = (*lamp)[3u];
                phi_655_ = (_e483 < (_e485 * _e487));
            }
            let _e491 = phi_655_;
            if _e491 {
                let _e492 = pos;
                let _e493 = gridLo;
                let _e495 = gridScale;
                uv_1 = clamp((((_e492 - _e493) * _e495) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e499 = uv_1;
                cell = min(floor(_e499), vec3<f32>(6f, 6f, 1f));
                let _e502 = uv_1;
                let _e503 = cell;
                w = (_e502 - _e503);
                let _e506 = cell[0u];
                x = i32(_e506);
                let _e508 = x;
                if (_e508 < 4i) {
                    let _e510 = x;
                    let _e513 = (*maskA)[(_e510 & 3i)];
                    local = _e513;
                } else {
                    let _e514 = x;
                    let _e517 = (*maskB)[(_e514 & 3i)];
                    local = _e517;
                }
                let _e518 = local;
                a0_ = _e518;
                let _e519 = x;
                if (_e519 < 3i) {
                    let _e521 = x;
                    let _e525 = (*maskA)[((_e521 + 1i) & 3i)];
                    local_1 = _e525;
                } else {
                    let _e526 = x;
                    let _e530 = (*maskB)[((_e526 + 1i) & 3i)];
                    local_1 = _e530;
                }
                let _e531 = local_1;
                a1_ = _e531;
                let _e532 = a0_;
                let _e533 = a1_;
                let _e534 = a0_;
                let _e535 = a1_;
                let _e538 = cell[1u];
                let _e541 = cell[2u];
                packedBits = ((vec4<f32>(_e532, _e533, _e534, _e535) * exp2((-(_e538) - (8f * _e541)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e547 = packedBits;
                bits = floor(_e547);
                let _e549 = bits;
                shifted = floor((_e549 * 0.5f));
                let _e552 = bits;
                let _e553 = shifted;
                let _e556 = shifted;
                let _e557 = shifted;
                let _e563 = w[1u];
                vis = mix((_e552 - (_e553 * 2f)), (_e556 - (floor((_e557 * 0.5f)) * 2f)), vec4(_e563));
                let _e566 = vis;
                let _e568 = vis;
                let _e571 = w[0u];
                slices = mix(_e566.xz, _e568.yw, vec2(_e571));
                let _e575 = slices[0u];
                let _e577 = slices[1u];
                let _e579 = w[2u];
                visibility = mix(_e575, _e577, _e579);
                let _e581 = d2_;
                let _e583 = (*lamp)[3u];
                let _e585 = (*lamp)[3u];
                radial = (1f - (_e581 / (_e583 * _e585)));
                let _e589 = direction;
                let _e590 = toLamp;
                let _e592 = d2_;
                mu = (dot(_e589, _e590) / sqrt((_e592 + 64f)));
                let _e596 = mu;
                denom = (1.2025f - (0.9f * _e596));
                let _e599 = denom;
                let _e600 = denom;
                phase = (0.7975f / (_e599 * sqrt(_e600)));
                let _e604 = transmission;
                let _e605 = nextT;
                let _e607 = visibility;
                let _e609 = radial;
                let _e611 = radial;
                let _e613 = phase;
                let _e615 = shaft;
                shaft = (_e615 + (((((_e604 - _e605) * _e607) * _e609) * _e611) * _e613));
            }
            let _e617 = nextT;
            transmission = _e617;
            continue;
        } else {
            break;
        }
        continuing {
            let _e618 = i;
            i = (_e618 + 1i);
        }
    }
    let _e620 = transmission;
    let _e621 = scatter;
    let _e622 = shaft;
    return vec3<f32>(_e620, _e621, _e622);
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_18: vec3<f32>;
    var param_19: vec3<f32>;
    var param_20: vec2<f32>;
    var param_21: f32;
    var fogAmount: f32;
    var phi_1212_: bool;
    var phi_1287_: bool;

    let _e193 = unnamed.fogEyeT[3u];
    if (_e193 > 0f) {
        let _e195 = fog_tex_coord_1;
        let _e197 = unnamed.fogEyeT;
        let _e201 = unnamed.fogEyeT;
        param_2 = _e201.xyz;
        param_3 = (_e195 - _e197.xyz);
        let _e204 = unnamed.fogDistanceVector;
        param_4 = _e204;
        let _e206 = unnamed.fogDepthVector;
        param_5 = _e206;
        let _e209 = unnamed.fogEyeT[3u];
        param_6 = _e209;
        let _e211 = unnamed.fogLamp;
        param_7 = _e211;
        let _e213 = unnamed.fogMaskA;
        param_8 = _e213;
        let _e215 = unnamed.fogMaskB;
        param_9 = _e215;
        let _e216 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e216;
        let _e218 = transfer[0u];
        opacity = (1f - _e218);
        let _e221 = unnamed.fogColor;
        let _e224 = transfer[1u];
        let _e227 = unnamed.fogRgb;
        let _e230 = transfer[2u];
        let _e233 = opacity;
        let _e236 = (((_e221.xyz * _e224) + (_e227.xyz * _e230)) / vec3(max(_e233, 0.000001f)));
        let _e237 = opacity;
        let _e240 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e236.x, _e236.y, _e236.z, (_e237 * _e240));
    } else {
        let _e249 = unnamed.packed_indices[0i][3u];
        let _e255 = unnamed.packed_indices[0i][3u];
        let _e260 = fog_tex_coord_1;
        let _e262 = textureSample(wired_bindless_images[(_e249 & 4095u)], wired_bindless_samplers[((_e255 >> bitcast<u32>(12i)) & 255u)], _e260.xy);
        let _e264 = unnamed.fogColor;
        fog = (_e262 * _e264);
    }
    let _e266 = frag_color0In_1;
    param_10 = _e266.xyz;
    let _e268 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e270 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e268.x, _e268.y, _e268.z, _e270);
    let _e275 = frag_color1In_1;
    param_11 = _e275.xyz;
    let _e277 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e279 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e277.x, _e277.y, _e277.z, _e279);
    param_12 = 0u;
    let _e284 = frag_tex_coord0_1;
    param_13 = _e284;
    param_14 = 0i;
    let _e285 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e285;
    param_15 = 1u;
    let _e286 = frag_tex_coord1_1;
    param_16 = _e286;
    param_17 = 1i;
    let _e287 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor1_ = _e287;
    let _e288 = sampledColor0_;
    let _e289 = frag_color0_;
    color0_ = (_e288 * _e289);
    if override_type_3_2 {
        let _e291 = sampledColor1_;
        let _e292 = frag_color1_;
        color1_ = (_e291 * _e292);
        let _e294 = color0_;
        let _e296 = color1_;
        let _e298 = (_e294.xyz + _e296.xyz);
        let _e300 = color0_[3u];
        let _e302 = color1_[3u];
        base = vec4<f32>(_e298.x, _e298.y, _e298.z, (_e300 * _e302));
    } else {
        if override_type_3_3 {
            let _e308 = sampledColor1_;
            let _e309 = frag_color1_;
            color1_1 = (_e308 * _e309);
            let _e312 = color0_[3u];
            let _e313 = color0_;
            color0_ = (_e313 * _e312);
            let _e316 = color1_1[3u];
            let _e317 = color1_1;
            color1_1 = (_e317 * _e316);
            let _e319 = color0_;
            let _e321 = color1_1;
            let _e323 = (_e319.xyz + _e321.xyz);
            let _e325 = color0_[3u];
            let _e327 = color1_1[3u];
            base = vec4<f32>(_e323.x, _e323.y, _e323.z, (_e325 * _e327));
        } else {
            if override_type_3_4 {
                let _e333 = sampledColor1_;
                let _e334 = frag_color1_;
                color1_2 = (_e333 * _e334);
                let _e337 = color0_[3u];
                let _e339 = color0_;
                color0_ = (_e339 * (1f - _e337));
                let _e342 = color1_2[3u];
                let _e344 = color1_2;
                color1_2 = (_e344 * (1f - _e342));
                let _e346 = color0_;
                let _e348 = color1_2;
                let _e350 = (_e346.xyz + _e348.xyz);
                let _e352 = color0_[3u];
                let _e354 = color1_2[3u];
                base = vec4<f32>(_e350.x, _e350.y, _e350.z, (_e352 * _e354));
            } else {
                if override_type_3_5 {
                    let _e360 = sampledColor1_;
                    let _e361 = frag_color1_;
                    color1_3 = (_e360 * _e361);
                    let _e363 = color0_;
                    let _e364 = color1_3;
                    let _e366 = color1_3[3u];
                    base = mix(_e363, _e364, vec4(_e366));
                } else {
                    if override_type_3_6 {
                        let _e369 = sampledColor1_;
                        let _e370 = frag_color1_;
                        color1_4 = (_e369 * _e370);
                        let _e372 = color1_4;
                        let _e373 = color0_;
                        let _e375 = color1_4[3u];
                        base = mix(_e372, _e373, vec4(_e375));
                    } else {
                        if override_type_3_7 {
                            let _e378 = sampledColor1_;
                            let _e379 = frag_color1_;
                            color1_5 = (_e378 * _e379);
                            let _e381 = color1_5;
                            let _e383 = color1_5[3u];
                            let _e386 = color0_;
                            base = ((_e381 + vec4(_e383)) * _e386);
                        } else {
                            let _e388 = sampledColor1_;
                            let _e389 = frag_color1_;
                            color1_6 = (_e388 * _e389);
                            let _e391 = color0_;
                            let _e393 = color1_6;
                            let _e395 = (_e391.xyz * _e393.xyz);
                            base[0u] = _e395.x;
                            base[1u] = _e395.y;
                            base[2u] = _e395.z;
                            let _e403 = color0_[3u];
                            let _e405 = color1_6[3u];
                            base[3u] = (_e403 * _e405);
                        }
                    }
                }
            }
        }
    }
    phi_1212_ = override_type_3_8;
    if override_type_3_8 {
        let _e409 = unnamed.worldLightParams;
        phi_1212_ = any((_e409.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e414 = phi_1212_;
    if _e414 {
        let _e417 = unnamed.worldLightParams[1u];
        wetness = clamp(_e417, 0f, 1f);
        let _e421 = unnamed.worldLightParams[2u];
        frost = clamp(_e421, 0f, 1f);
        let _e423 = base;
        luminance = dot(_e423.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e426 = wetness;
        let _e428 = base;
        let _e430 = (_e428.xyz * mix(1f, 0.82f, _e426));
        base[0u] = _e430.x;
        base[1u] = _e430.y;
        base[2u] = _e430.z;
        let _e437 = base;
        let _e439 = luminance;
        let _e441 = luminance;
        let _e443 = luminance;
        let _e445 = frost;
        let _e448 = mix(_e437.xyz, vec3<f32>((_e439 * 0.88f), (_e441 * 0.94f), _e443), vec3((_e445 * 0.55f)));
        base[0u] = _e448.x;
        base[1u] = _e448.y;
        base[2u] = _e448.z;
    }
    let _e457 = unnamed.materialFactors[0u];
    if (_e457 >= 0f) {
        let _e460 = unnamed.materialBaseColor;
        let _e461 = base;
        base = (_e461 * _e460);
    }
    let _e466 = unnamed.packed_indices[2i][3u];
    let _e468 = ((_e466 != 0u) && override_type_3_9);
    phi_1287_ = _e468;
    if _e468 {
        let _e469 = textureDimensions(gtaoMap, 0i);
        phi_1287_ = (vec2<i32>(_e469).x > 8i);
    }
    let _e474 = phi_1287_;
    if _e474 {
        let _e475 = sampledColor0_;
        tint_1 = _e475.xyz;
        if override_type_3_10 {
            let _e477 = sampledColor1_;
            tint_1 = _e477.xyz;
        }
        let _e479 = sampledColor0_;
        baked_1 = _e479.xyz;
        if override_type_3_11 {
            let _e481 = sampledColor1_;
            baked_1 = _e481.xyz;
        }
        let _e483 = gl_FragCoord_1;
        let _e486 = textureLoad(gtaoMap, vec2<i32>(_e483.xy), 0i);
        let _e487 = tint_1;
        param_18 = _e487;
        let _e488 = baked_1;
        param_19 = _e488;
        param_20 = _e486.xy;
        let _e491 = gl_FragCoord_1[3u];
        param_21 = _e491;
        let _e492 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_18), (&param_19), (&param_20), (&param_21));
        let _e493 = base;
        let _e495 = (_e493.xyz * _e492);
        base[0u] = _e495.x;
        base[1u] = _e495.y;
        base[2u] = _e495.z;
    }
    let _e502 = color0_;
    let _e505 = unnamed.emissionRadiance;
    let _e508 = base;
    let _e510 = (_e508.xyz + (_e502.xyz * _e505.xyz));
    base[0u] = _e510.x;
    base[1u] = _e510.y;
    base[2u] = _e510.z;
    let _e517 = wired_advanced_fog_enabled_u0028_();
    if _e517 {
        let _e518 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e518;
        if override_type_3_12 {
            let _e519 = fogAmount;
            let _e521 = base;
            let _e523 = (_e521.xyz * (1f - _e519));
            base[0u] = _e523.x;
            base[1u] = _e523.y;
            base[2u] = _e523.z;
        } else {
            if override_type_3_13 {
                let _e530 = fogAmount;
                let _e532 = base;
                base = (_e532 * (1f - _e530));
            } else {
                if override_type_3_14 {
                    let _e534 = fogAmount;
                    let _e537 = base[3u];
                    base[3u] = (_e537 * (1f - _e534));
                } else {
                    let _e540 = base;
                    let _e543 = unnamed.advancedFogColorDensity;
                    let _e545 = fogAmount;
                    let _e547 = mix(_e540.xyz, _e543.xyz, vec3(_e545));
                    base[0u] = _e547.x;
                    base[1u] = _e547.y;
                    base[2u] = _e547.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e554 = base;
            let _e557 = fog[3u];
            let _e559 = (_e554.xyz * (1f - _e557));
            base[0u] = _e559.x;
            base[1u] = _e559.y;
            base[2u] = _e559.z;
        } else {
            if override_type_3_16 {
                let _e566 = base;
                let _e568 = fog[3u];
                base = (_e566 * (1f - _e568));
            } else {
                if override_type_3_17 {
                    let _e572 = base[3u];
                    let _e574 = fog[3u];
                    base[3u] = (_e572 * (1f - _e574));
                } else {
                    let _e578 = base;
                    let _e579 = fog;
                    let _e581 = fog[3u];
                    base = mix(_e578, _e579, vec4(_e581));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e585 = base[3u];
        if (_e585 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e587 = base;
            let _e589 = base;
            if (dot(_e587.xyz, _e589.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e593 = base;
    out_color = _e593;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e13 = out_color;
    return _e13;
}
