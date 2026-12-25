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
override override_type_6_3: bool = (lightmap_slot != 0i);
override override_type_6_4: bool = (lightmap_slot == 1i);
override override_type_6_5: bool = (lightmap_slot == 2i);
@id(10) override acff: i32 = 0i;
override override_type_6_6: bool = (acff == 1i);
override override_type_6_7: bool = (acff == 2i);
override override_type_6_8: bool = (acff == 3i);
override override_type_6_9: bool = (acff == 1i);
override override_type_6_10: bool = (acff == 2i);
override override_type_6_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_12: bool = (discard_mode == 1i);
override override_type_6_13: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e152 = (*sceneColor)[0u];
    let _e154 = (*sceneColor)[1u];
    let _e156 = (*sceneColor)[2u];
    let _e161 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e152, max(_e154, _e156)), 0f, 1f), 0f, 0f, clamp(_e161, 0f, 1f));
    return;
}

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
    var phi_679_: bool;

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
            phi_679_ = _e482;
            if _e482 {
                let _e483 = d2_;
                let _e485 = (*lamp)[3u];
                let _e487 = (*lamp)[3u];
                phi_679_ = (_e483 < (_e485 * _e487));
            }
            let _e491 = phi_679_;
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
    var param_21: f32;
    var param_22: vec4<f32>;
    var phi_1135_: bool;
    var phi_1210_: bool;

    let _e189 = unnamed.fogEyeT[3u];
    if (_e189 > 0f) {
        let _e191 = fog_tex_coord_1;
        let _e193 = unnamed.fogEyeT;
        let _e197 = unnamed.fogEyeT;
        param_2 = _e197.xyz;
        param_3 = (_e191 - _e193.xyz);
        let _e200 = unnamed.fogDistanceVector;
        param_4 = _e200;
        let _e202 = unnamed.fogDepthVector;
        param_5 = _e202;
        let _e205 = unnamed.fogEyeT[3u];
        param_6 = _e205;
        let _e207 = unnamed.fogLamp;
        param_7 = _e207;
        let _e209 = unnamed.fogMaskA;
        param_8 = _e209;
        let _e211 = unnamed.fogMaskB;
        param_9 = _e211;
        let _e212 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e212;
        let _e214 = transfer[0u];
        opacity = (1f - _e214);
        let _e217 = unnamed.fogColor;
        let _e220 = transfer[1u];
        let _e223 = unnamed.fogRgb;
        let _e226 = transfer[2u];
        let _e229 = opacity;
        let _e232 = (((_e217.xyz * _e220) + (_e223.xyz * _e226)) / vec3(max(_e229, 0.000001f)));
        let _e233 = opacity;
        let _e236 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e232.x, _e232.y, _e232.z, (_e233 * _e236));
    } else {
        let _e245 = unnamed.packed_indices[0i][3u];
        let _e251 = unnamed.packed_indices[0i][3u];
        let _e256 = fog_tex_coord_1;
        let _e258 = textureSample(wired_bindless_images[(_e245 & 4095u)], wired_bindless_samplers[((_e251 >> bitcast<u32>(12i)) & 255u)], _e256.xy);
        let _e260 = unnamed.fogColor;
        fog = (_e258 * _e260);
    }
    let _e262 = frag_color0In_1;
    param_10 = _e262.xyz;
    let _e264 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e266 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e264.x, _e264.y, _e264.z, _e266);
    param_11 = 0u;
    let _e271 = frag_tex_coord0_1;
    param_12 = _e271;
    param_13 = 0i;
    let _e272 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e272;
    param_14 = 1u;
    let _e273 = frag_tex_coord1_1;
    param_15 = _e273;
    param_16 = 1i;
    let _e274 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e274;
    let _e275 = sampledColor0_;
    let _e276 = frag_color0_;
    color0_ = (_e275 * _e276);
    if override_type_6_ {
        let _e278 = sampledColor1_;
        color1_ = _e278;
        let _e279 = color0_;
        let _e281 = color1_;
        let _e283 = (_e279.xyz + _e281.xyz);
        let _e285 = color0_[3u];
        let _e287 = color1_[3u];
        base = vec4<f32>(_e283.x, _e283.y, _e283.z, (_e285 * _e287));
    } else {
        if override_type_6_1 {
            let _e293 = sampledColor1_;
            let _e294 = frag_color0_;
            color1_1 = (_e293 * _e294);
            let _e296 = color0_;
            let _e298 = color1_1;
            let _e300 = (_e296.xyz + _e298.xyz);
            let _e302 = color0_[3u];
            let _e304 = color1_1[3u];
            base = vec4<f32>(_e300.x, _e300.y, _e300.z, (_e302 * _e304));
        } else {
            let _e310 = sampledColor1_;
            color1_2 = _e310;
            let _e311 = color0_;
            let _e313 = color1_2;
            let _e315 = (_e311.xyz * _e313.xyz);
            base[0u] = _e315.x;
            base[1u] = _e315.y;
            base[2u] = _e315.z;
            let _e323 = color0_[3u];
            let _e325 = color1_2[3u];
            base[3u] = (_e323 * _e325);
        }
    }
    phi_1135_ = override_type_6_2;
    if override_type_6_2 {
        let _e329 = unnamed.worldLightParams;
        phi_1135_ = any((_e329.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e334 = phi_1135_;
    if _e334 {
        let _e337 = unnamed.worldLightParams[1u];
        wetness = clamp(_e337, 0f, 1f);
        let _e341 = unnamed.worldLightParams[2u];
        frost = clamp(_e341, 0f, 1f);
        let _e343 = base;
        luminance = dot(_e343.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e346 = wetness;
        let _e348 = base;
        let _e350 = (_e348.xyz * mix(1f, 0.82f, _e346));
        base[0u] = _e350.x;
        base[1u] = _e350.y;
        base[2u] = _e350.z;
        let _e357 = base;
        let _e359 = luminance;
        let _e361 = luminance;
        let _e363 = luminance;
        let _e365 = frost;
        let _e368 = mix(_e357.xyz, vec3<f32>((_e359 * 0.88f), (_e361 * 0.94f), _e363), vec3((_e365 * 0.55f)));
        base[0u] = _e368.x;
        base[1u] = _e368.y;
        base[2u] = _e368.z;
    }
    let _e377 = unnamed.materialFactors[0u];
    if (_e377 >= 0f) {
        let _e380 = unnamed.materialBaseColor;
        let _e381 = base;
        base = (_e381 * _e380);
    }
    let _e386 = unnamed.packed_indices[2i][3u];
    let _e388 = ((_e386 != 0u) && override_type_6_3);
    phi_1210_ = _e388;
    if _e388 {
        let _e389 = textureDimensions(gtaoMap, 0i);
        phi_1210_ = (vec2<i32>(_e389).x > 8i);
    }
    let _e394 = phi_1210_;
    if _e394 {
        let _e395 = sampledColor0_;
        tint_1 = _e395.xyz;
        if override_type_6_4 {
            let _e397 = sampledColor1_;
            tint_1 = _e397.xyz;
        }
        let _e399 = sampledColor0_;
        baked_1 = _e399.xyz;
        if override_type_6_5 {
            let _e401 = sampledColor1_;
            baked_1 = _e401.xyz;
        }
        let _e403 = gl_FragCoord_1;
        let _e406 = textureLoad(gtaoMap, vec2<i32>(_e403.xy), 0i);
        let _e407 = tint_1;
        param_17 = _e407;
        let _e408 = baked_1;
        param_18 = _e408;
        param_19 = _e406.xy;
        let _e411 = gl_FragCoord_1[3u];
        param_20 = _e411;
        let _e412 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
        let _e413 = base;
        let _e415 = (_e413.xyz * _e412);
        base[0u] = _e415.x;
        base[1u] = _e415.y;
        base[2u] = _e415.z;
    }
    let _e422 = color0_;
    let _e425 = unnamed.emissionRadiance;
    let _e428 = base;
    let _e430 = (_e428.xyz + (_e422.xyz * _e425.xyz));
    base[0u] = _e430.x;
    base[1u] = _e430.y;
    base[2u] = _e430.z;
    let _e437 = wired_advanced_fog_enabled_u0028_();
    if _e437 {
        let _e438 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e438;
        if override_type_6_6 {
            let _e439 = fogAmount;
            let _e441 = base;
            let _e443 = (_e441.xyz * (1f - _e439));
            base[0u] = _e443.x;
            base[1u] = _e443.y;
            base[2u] = _e443.z;
        } else {
            if override_type_6_7 {
                let _e450 = fogAmount;
                let _e452 = base;
                base = (_e452 * (1f - _e450));
            } else {
                if override_type_6_8 {
                    let _e454 = fogAmount;
                    let _e457 = base[3u];
                    base[3u] = (_e457 * (1f - _e454));
                } else {
                    let _e460 = base;
                    let _e463 = unnamed.advancedFogColorDensity;
                    let _e465 = fogAmount;
                    let _e467 = mix(_e460.xyz, _e463.xyz, vec3(_e465));
                    base[0u] = _e467.x;
                    base[1u] = _e467.y;
                    base[2u] = _e467.z;
                }
            }
        }
    } else {
        if override_type_6_9 {
            let _e474 = base;
            let _e477 = fog[3u];
            let _e479 = (_e474.xyz * (1f - _e477));
            base[0u] = _e479.x;
            base[1u] = _e479.y;
            base[2u] = _e479.z;
        } else {
            if override_type_6_10 {
                let _e486 = base;
                let _e488 = fog[3u];
                base = (_e486 * (1f - _e488));
            } else {
                if override_type_6_11 {
                    let _e492 = base[3u];
                    let _e494 = fog[3u];
                    base[3u] = (_e492 * (1f - _e494));
                } else {
                    let _e498 = base;
                    let _e499 = fog;
                    let _e501 = fog[3u];
                    base = mix(_e498, _e499, vec4(_e501));
                }
            }
        }
    }
    if override_type_6_12 {
        let _e505 = base[3u];
        if (_e505 == 0f) {
            discard;
        }
    } else {
        if override_type_6_13 {
            let _e507 = base;
            let _e509 = base;
            if (dot(_e507.xyz, _e509.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e513 = base;
    out_color = _e513;
    param_21 = 1f;
    let _e514 = base;
    param_22 = _e514;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
