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
override override_type_6_2: bool = (override_type_6_ || override_type_6_1);
override override_type_6_3: bool = (tex_mode == 3i);
override override_type_6_4: bool = (tex_mode == 4i);
override override_type_6_5: bool = (tex_mode == 5i);
override override_type_6_6: bool = (tex_mode == 6i);
override override_type_6_7: bool = (tex_mode == 7i);
override override_type_6_8: bool = (lightmap_slot != 0i);
override override_type_6_9: bool = (lightmap_slot != 0i);
override override_type_6_10: bool = (lightmap_slot == 1i);
override override_type_6_11: bool = (lightmap_slot == 2i);
@id(10) override acff: i32 = 0i;
override override_type_6_12: bool = (acff == 1i);
override override_type_6_13: bool = (acff == 2i);
override override_type_6_14: bool = (acff == 3i);
override override_type_6_15: bool = (acff == 1i);
override override_type_6_16: bool = (acff == 2i);
override override_type_6_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_18: bool = (discard_mode == 1i);
override override_type_6_19: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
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
    let _e159 = (*sceneColor)[0u];
    let _e161 = (*sceneColor)[1u];
    let _e163 = (*sceneColor)[2u];
    let _e168 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e159, max(_e161, _e163)), 0f, 1f), 0f, 0f, clamp(_e168, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e159 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e159 + 0.5f));
    let _e164 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e166 = fogType;
    let _e169 = fogType;
    return (((_e164 > 0.5f) && (_e166 >= 1i)) && (_e169 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e159 = wired_advanced_fog_enabled_u0028_();
    if !(_e159) {
        return 0f;
    }
    let _e162 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e162, 0.000001f));
    let _e167 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e167 + 0.5f));
    let _e170 = fogType_1;
    if (_e170 == 1i) {
        let _e174 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e174 <= 0f) {
            return 0f;
        }
        let _e176 = viewDepth;
        let _e179 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e176 / _e179), 0f, 1f);
    }
    let _e184 = unnamed.advancedFogColorDensity[3u];
    let _e186 = viewDepth;
    opticalDepth = (max(_e184, 0f) * _e186);
    let _e188 = fogType_1;
    if (_e188 == 2i) {
        let _e190 = opticalDepth;
        return clamp((1f - exp(-(_e190))), 0f, 1f);
    }
    let _e195 = opticalDepth;
    let _e196 = opticalDepth;
    return clamp((1f - exp(-((_e195 * _e196)))), 0f, 1f);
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

    let _e169 = (*hist)[1u];
    let _e170 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e169 * _e170) - 1f))));
    let _e177 = (*hist)[0u];
    raw = clamp(_e177, 0f, 1f);
    let _e179 = raw;
    let _e180 = raw;
    let _e184 = confidence;
    v = mix(1f, (_e179 * (0.35f + (0.65f * _e180))), _e184);
    let _e186 = (*tint);
    c = clamp(_e186, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e188 = c;
    let _e191 = v;
    let _e193 = c;
    let _e197 = v;
    let _e199 = c;
    let _e203 = v;
    bounce = (((((((((_e188 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e191) - (_e193 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e197) + (_e199 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e203);
    let _e205 = (*baked);
    light = dot(_e205, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e207 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e207)));
    let _e211 = weight;
    let _e213 = v;
    let _e215 = v;
    gain = (1f - (((0.72f * _e211) * _e213) * (1f - _e215)));
    let _e219 = gain;
    let _e220 = bounce;
    let _e221 = v;
    let _e224 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e220, vec3(_e221), vec3<f32>(1f, 1f, 1f)), vec3(_e224)) * _e219);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e159 = (*rgb);
    let _e162 = unnamed.worldLightParams[0u];
    boosted = (_e159 * _e162);
    let _e165 = boosted[0u];
    let _e167 = boosted[1u];
    let _e169 = boosted[2u];
    peak = max(_e165, max(_e167, _e169));
    let _e172 = peak;
    if (_e172 > 1f) {
        let _e174 = peak;
        let _e175 = boosted;
        boosted = (_e175 / vec3(_e174));
    }
    let _e178 = boosted;
    return _e178;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e160 = (*c_1);
    (*c_1) = max(_e160, vec3<f32>(0f, 0f, 0f));
    let _e162 = (*c_1);
    cutoff = (_e162 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e164 = (*c_1);
    lo = (_e164 / vec3(12.92f));
    let _e167 = (*c_1);
    hi = pow(((_e167 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e172 = hi;
    let _e173 = lo;
    let _e174 = cutoff;
    return mix(_e172, _e173, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e174));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e162 = (*role);
    let _e164 = (*role);
    let _e169 = unnamed.packed_indices[(_e162 / 4u)][(_e164 % 4u)];
    let _e172 = (*role);
    let _e174 = (*role);
    let _e179 = unnamed.packed_indices[(_e172 / 4u)][(_e174 % 4u)];
    let _e184 = (*uv);
    let _e185 = textureSample(wired_bindless_images[(_e169 & 4095u)], wired_bindless_samplers[((_e179 >> bitcast<u32>(12i)) & 255u)], _e184);
    c_2 = _e185;
    let _e186 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e186))) == 0i) {
        let _e191 = c_2;
        param = _e191.xyz;
        let _e193 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e193.x;
        c_2[1u] = _e193.y;
        c_2[2u] = _e193.z;
    }
    let _e200 = (*slot);
    if (lightmap_slot == (_e200 + 1i)) {
        let _e203 = c_2;
        param_1 = _e203.xyz;
        let _e205 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e205.x;
        c_2[1u] = _e205.y;
        c_2[2u] = _e205.z;
    }
    let _e212 = c_2;
    return _e212;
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

    let _e224 = (*lower);
    lo_1 = _e224.xyz;
    let _e226 = (*upper);
    hi_1 = _e226.xyz;
    let _e228 = (*ray);
    let _e231 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e228)) / max(abs(_e231), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e235 = lo_1;
    let _e236 = (*eye);
    let _e238 = inv;
    a = ((_e235 - _e236) * _e238);
    let _e240 = hi_1;
    let _e241 = (*eye);
    let _e243 = inv;
    b = ((_e240 - _e241) * _e243);
    let _e245 = a;
    let _e246 = b;
    nearT = min(_e245, _e246);
    let _e248 = a;
    let _e249 = b;
    farT = max(_e248, _e249);
    let _e252 = nearT[0u];
    let _e254 = nearT[1u];
    let _e256 = nearT[2u];
    enter = max(0f, max(_e252, max(_e254, _e256)));
    let _e261 = farT[0u];
    let _e263 = farT[1u];
    let _e265 = farT[2u];
    leave = min(1f, min(_e261, min(_e263, _e265)));
    let _e269 = leave;
    let _e270 = enter;
    if (_e269 <= _e270) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e273 = (*lower)[3u];
    let _e275 = scale;
    p = floor((vec4(_e273) / _e275));
    let _e279 = (*upper)[3u];
    let _e281 = scale;
    q = floor((vec4(_e279) / _e281));
    let _e284 = p;
    let _e285 = p;
    p = ((_e284 - (floor((_e285 / vec4(64f))) * 64f)) / vec4(63f));
    let _e293 = q;
    let _e294 = q;
    q = ((_e293 - (floor((_e294 / vec4(64f))) * 64f)) / vec4(63f));
    let _e302 = hi_1;
    let _e303 = lo_1;
    extent = ((_e302 - _e303) + vec3<f32>(0f, 0f, 128f));
    let _e306 = lo_1;
    let _e307 = p;
    let _e309 = extent;
    lightA = (_e306 + (_e307.xyz * _e309));
    let _e312 = lo_1;
    let _e313 = q;
    let _e315 = extent;
    lightB = (_e312 + (_e313.xyz * _e315));
    let _e319 = hi_1[2u];
    let _e321 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e319 - _e321) * 0.4f)));
    let _e326 = (*ray);
    distanceToSurface = max(length(_e326), 0.0001f);
    let _e329 = (*ray);
    let _e330 = distanceToSurface;
    direction = (_e329 / vec3(_e330));
    let _e333 = leave;
    let _e334 = enter;
    strideT = ((_e333 - _e334) * 0.25f);
    let _e337 = distanceToSurface;
    let _e338 = strideT;
    let _e340 = (*extinction);
    stepStops = ((_e337 * _e338) * _e340);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e342 = lo_1;
    let _e343 = (*lamp);
    let _e346 = (*lamp)[3u];
    gridLo = max(_e342, (_e343.xyz - vec3(_e346)));
    let _e350 = hi_1;
    let _e351 = (*lamp);
    let _e354 = (*lamp)[3u];
    gridHi = min(_e350, (_e351.xyz + vec3(_e354)));
    let _e358 = gridHi;
    let _e359 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e358 - _e359), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e363 = i;
        if (_e363 < 4i) {
            let _e365 = (*eye);
            let _e366 = (*ray);
            let _e367 = enter;
            let _e368 = i;
            let _e371 = strideT;
            pos = (_e365 + (_e366 * (_e367 + ((f32(_e368) + 0.5f) * _e371))));
            let _e377 = hi_1[2u];
            let _e379 = pos[2u];
            height = max((_e377 - _e379), 0f);
            let _e382 = pos;
            fold = sin(dot(_e382, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e385 = fold;
            let _e386 = pos;
            let _e388 = fold;
            strata = (_e385 * sin((dot(_e386, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e388)));
            let _e392 = height;
            let _e393 = strata;
            layer = max(0f, (_e392 * (1f + (0.32f * _e393))));
            let _e398 = edge;
            let _e399 = layer;
            let _e401 = height;
            let _e407 = strata;
            density = ((smoothstep(0f, _e398, _e399) * (0.78f + (0.42f * min((_e401 / 64f), 1f)))) * (1f + (0.22f * _e407)));
            let _e411 = transmission;
            let _e412 = stepStops;
            let _e414 = density;
            nextT = (_e411 * exp2((-(_e412) * _e414)));
            let _e418 = lightA;
            let _e419 = pos;
            da = (_e418 - _e419);
            let _e421 = lightB;
            let _e422 = pos;
            db = (_e421 - _e422);
            let _e424 = da;
            let _e425 = da;
            fallA = (16384f / (16384f + dot(_e424, _e425)));
            let _e429 = db;
            let _e430 = db;
            fallB = (16384f / (16384f + dot(_e429, _e430)));
            let _e435 = p[3u];
            let _e436 = fallA;
            let _e438 = direction;
            let _e439 = da;
            let _e442 = fallA;
            let _e449 = q[3u];
            let _e450 = fallB;
            let _e452 = direction;
            let _e453 = db;
            let _e456 = fallB;
            direct = (((_e435 * _e436) * (1f + (((0.65f * dot(_e438, _e439)) * sqrt(_e442)) / 128f))) + ((_e449 * _e450) * (1f + (((0.65f * dot(_e452, _e453)) * sqrt(_e456)) / 128f))));
            let _e464 = p[3u];
            let _e466 = q[3u];
            let _e470 = direct;
            source = ((1f - (0.12f * max(_e464, _e466))) + (1.1f * _e470));
            let _e473 = transmission;
            let _e474 = nextT;
            let _e476 = source;
            let _e478 = scatter;
            scatter = (_e478 + ((_e473 - _e474) * _e476));
            let _e480 = (*lamp);
            let _e482 = pos;
            toLamp = (_e480.xyz - _e482);
            let _e484 = toLamp;
            let _e485 = toLamp;
            d2_ = dot(_e484, _e485);
            let _e488 = (*lamp)[3u];
            let _e489 = (_e488 > 0f);
            phi_679_ = _e489;
            if _e489 {
                let _e490 = d2_;
                let _e492 = (*lamp)[3u];
                let _e494 = (*lamp)[3u];
                phi_679_ = (_e490 < (_e492 * _e494));
            }
            let _e498 = phi_679_;
            if _e498 {
                let _e499 = pos;
                let _e500 = gridLo;
                let _e502 = gridScale;
                uv_1 = clamp((((_e499 - _e500) * _e502) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e506 = uv_1;
                cell = min(floor(_e506), vec3<f32>(6f, 6f, 1f));
                let _e509 = uv_1;
                let _e510 = cell;
                w = (_e509 - _e510);
                let _e513 = cell[0u];
                x = i32(_e513);
                let _e515 = x;
                if (_e515 < 4i) {
                    let _e517 = x;
                    let _e520 = (*maskA)[(_e517 & 3i)];
                    local = _e520;
                } else {
                    let _e521 = x;
                    let _e524 = (*maskB)[(_e521 & 3i)];
                    local = _e524;
                }
                let _e525 = local;
                a0_ = _e525;
                let _e526 = x;
                if (_e526 < 3i) {
                    let _e528 = x;
                    let _e532 = (*maskA)[((_e528 + 1i) & 3i)];
                    local_1 = _e532;
                } else {
                    let _e533 = x;
                    let _e537 = (*maskB)[((_e533 + 1i) & 3i)];
                    local_1 = _e537;
                }
                let _e538 = local_1;
                a1_ = _e538;
                let _e539 = a0_;
                let _e540 = a1_;
                let _e541 = a0_;
                let _e542 = a1_;
                let _e545 = cell[1u];
                let _e548 = cell[2u];
                packedBits = ((vec4<f32>(_e539, _e540, _e541, _e542) * exp2((-(_e545) - (8f * _e548)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e554 = packedBits;
                bits = floor(_e554);
                let _e556 = bits;
                shifted = floor((_e556 * 0.5f));
                let _e559 = bits;
                let _e560 = shifted;
                let _e563 = shifted;
                let _e564 = shifted;
                let _e570 = w[1u];
                vis = mix((_e559 - (_e560 * 2f)), (_e563 - (floor((_e564 * 0.5f)) * 2f)), vec4(_e570));
                let _e573 = vis;
                let _e575 = vis;
                let _e578 = w[0u];
                slices = mix(_e573.xz, _e575.yw, vec2(_e578));
                let _e582 = slices[0u];
                let _e584 = slices[1u];
                let _e586 = w[2u];
                visibility = mix(_e582, _e584, _e586);
                let _e588 = d2_;
                let _e590 = (*lamp)[3u];
                let _e592 = (*lamp)[3u];
                radial = (1f - (_e588 / (_e590 * _e592)));
                let _e596 = direction;
                let _e597 = toLamp;
                let _e599 = d2_;
                mu = (dot(_e596, _e597) / sqrt((_e599 + 64f)));
                let _e603 = mu;
                denom = (1.2025f - (0.9f * _e603));
                let _e606 = denom;
                let _e607 = denom;
                phase = (0.7975f / (_e606 * sqrt(_e607)));
                let _e611 = transmission;
                let _e612 = nextT;
                let _e614 = visibility;
                let _e616 = radial;
                let _e618 = radial;
                let _e620 = phase;
                let _e622 = shaft;
                shaft = (_e622 + (((((_e611 - _e612) * _e614) * _e616) * _e618) * _e620));
            }
            let _e624 = nextT;
            transmission = _e624;
            continue;
        } else {
            break;
        }
        continuing {
            let _e625 = i;
            i = (_e625 + 1i);
        }
    }
    let _e627 = transmission;
    let _e628 = scatter;
    let _e629 = shaft;
    return vec3<f32>(_e627, _e628, _e629);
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
    var param_22: f32;
    var param_23: vec4<f32>;
    var phi_1236_: bool;
    var phi_1311_: bool;

    let _e202 = unnamed.fogEyeT[3u];
    if (_e202 > 0f) {
        let _e204 = fog_tex_coord_1;
        let _e206 = unnamed.fogEyeT;
        let _e210 = unnamed.fogEyeT;
        param_2 = _e210.xyz;
        param_3 = (_e204 - _e206.xyz);
        let _e213 = unnamed.fogDistanceVector;
        param_4 = _e213;
        let _e215 = unnamed.fogDepthVector;
        param_5 = _e215;
        let _e218 = unnamed.fogEyeT[3u];
        param_6 = _e218;
        let _e220 = unnamed.fogLamp;
        param_7 = _e220;
        let _e222 = unnamed.fogMaskA;
        param_8 = _e222;
        let _e224 = unnamed.fogMaskB;
        param_9 = _e224;
        let _e225 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e225;
        let _e227 = transfer[0u];
        opacity = (1f - _e227);
        let _e230 = unnamed.fogColor;
        let _e233 = transfer[1u];
        let _e236 = unnamed.fogRgb;
        let _e239 = transfer[2u];
        let _e242 = opacity;
        let _e245 = (((_e230.xyz * _e233) + (_e236.xyz * _e239)) / vec3(max(_e242, 0.000001f)));
        let _e246 = opacity;
        let _e249 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e245.x, _e245.y, _e245.z, (_e246 * _e249));
    } else {
        let _e258 = unnamed.packed_indices[0i][3u];
        let _e264 = unnamed.packed_indices[0i][3u];
        let _e269 = fog_tex_coord_1;
        let _e271 = textureSample(wired_bindless_images[(_e258 & 4095u)], wired_bindless_samplers[((_e264 >> bitcast<u32>(12i)) & 255u)], _e269.xy);
        let _e273 = unnamed.fogColor;
        fog = (_e271 * _e273);
    }
    let _e275 = frag_color0In_1;
    param_10 = _e275.xyz;
    let _e277 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e279 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e277.x, _e277.y, _e277.z, _e279);
    let _e284 = frag_color1In_1;
    param_11 = _e284.xyz;
    let _e286 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e288 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e286.x, _e286.y, _e286.z, _e288);
    param_12 = 0u;
    let _e293 = frag_tex_coord0_1;
    param_13 = _e293;
    param_14 = 0i;
    let _e294 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e294;
    param_15 = 1u;
    let _e295 = frag_tex_coord1_1;
    param_16 = _e295;
    param_17 = 1i;
    let _e296 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor1_ = _e296;
    let _e297 = sampledColor0_;
    let _e298 = frag_color0_;
    color0_ = (_e297 * _e298);
    if override_type_6_2 {
        let _e300 = sampledColor1_;
        let _e301 = frag_color1_;
        color1_ = (_e300 * _e301);
        let _e303 = color0_;
        let _e305 = color1_;
        let _e307 = (_e303.xyz + _e305.xyz);
        let _e309 = color0_[3u];
        let _e311 = color1_[3u];
        base = vec4<f32>(_e307.x, _e307.y, _e307.z, (_e309 * _e311));
    } else {
        if override_type_6_3 {
            let _e317 = sampledColor1_;
            let _e318 = frag_color1_;
            color1_1 = (_e317 * _e318);
            let _e321 = color0_[3u];
            let _e322 = color0_;
            color0_ = (_e322 * _e321);
            let _e325 = color1_1[3u];
            let _e326 = color1_1;
            color1_1 = (_e326 * _e325);
            let _e328 = color0_;
            let _e330 = color1_1;
            let _e332 = (_e328.xyz + _e330.xyz);
            let _e334 = color0_[3u];
            let _e336 = color1_1[3u];
            base = vec4<f32>(_e332.x, _e332.y, _e332.z, (_e334 * _e336));
        } else {
            if override_type_6_4 {
                let _e342 = sampledColor1_;
                let _e343 = frag_color1_;
                color1_2 = (_e342 * _e343);
                let _e346 = color0_[3u];
                let _e348 = color0_;
                color0_ = (_e348 * (1f - _e346));
                let _e351 = color1_2[3u];
                let _e353 = color1_2;
                color1_2 = (_e353 * (1f - _e351));
                let _e355 = color0_;
                let _e357 = color1_2;
                let _e359 = (_e355.xyz + _e357.xyz);
                let _e361 = color0_[3u];
                let _e363 = color1_2[3u];
                base = vec4<f32>(_e359.x, _e359.y, _e359.z, (_e361 * _e363));
            } else {
                if override_type_6_5 {
                    let _e369 = sampledColor1_;
                    let _e370 = frag_color1_;
                    color1_3 = (_e369 * _e370);
                    let _e372 = color0_;
                    let _e373 = color1_3;
                    let _e375 = color1_3[3u];
                    base = mix(_e372, _e373, vec4(_e375));
                } else {
                    if override_type_6_6 {
                        let _e378 = sampledColor1_;
                        let _e379 = frag_color1_;
                        color1_4 = (_e378 * _e379);
                        let _e381 = color1_4;
                        let _e382 = color0_;
                        let _e384 = color1_4[3u];
                        base = mix(_e381, _e382, vec4(_e384));
                    } else {
                        if override_type_6_7 {
                            let _e387 = sampledColor1_;
                            let _e388 = frag_color1_;
                            color1_5 = (_e387 * _e388);
                            let _e390 = color1_5;
                            let _e392 = color1_5[3u];
                            let _e395 = color0_;
                            base = ((_e390 + vec4(_e392)) * _e395);
                        } else {
                            let _e397 = sampledColor1_;
                            let _e398 = frag_color1_;
                            color1_6 = (_e397 * _e398);
                            let _e400 = color0_;
                            let _e402 = color1_6;
                            let _e404 = (_e400.xyz * _e402.xyz);
                            base[0u] = _e404.x;
                            base[1u] = _e404.y;
                            base[2u] = _e404.z;
                            let _e412 = color0_[3u];
                            let _e414 = color1_6[3u];
                            base[3u] = (_e412 * _e414);
                        }
                    }
                }
            }
        }
    }
    phi_1236_ = override_type_6_8;
    if override_type_6_8 {
        let _e418 = unnamed.worldLightParams;
        phi_1236_ = any((_e418.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e423 = phi_1236_;
    if _e423 {
        let _e426 = unnamed.worldLightParams[1u];
        wetness = clamp(_e426, 0f, 1f);
        let _e430 = unnamed.worldLightParams[2u];
        frost = clamp(_e430, 0f, 1f);
        let _e432 = base;
        luminance = dot(_e432.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e435 = wetness;
        let _e437 = base;
        let _e439 = (_e437.xyz * mix(1f, 0.82f, _e435));
        base[0u] = _e439.x;
        base[1u] = _e439.y;
        base[2u] = _e439.z;
        let _e446 = base;
        let _e448 = luminance;
        let _e450 = luminance;
        let _e452 = luminance;
        let _e454 = frost;
        let _e457 = mix(_e446.xyz, vec3<f32>((_e448 * 0.88f), (_e450 * 0.94f), _e452), vec3((_e454 * 0.55f)));
        base[0u] = _e457.x;
        base[1u] = _e457.y;
        base[2u] = _e457.z;
    }
    let _e466 = unnamed.materialFactors[0u];
    if (_e466 >= 0f) {
        let _e469 = unnamed.materialBaseColor;
        let _e470 = base;
        base = (_e470 * _e469);
    }
    let _e475 = unnamed.packed_indices[2i][3u];
    let _e477 = ((_e475 != 0u) && override_type_6_9);
    phi_1311_ = _e477;
    if _e477 {
        let _e478 = textureDimensions(gtaoMap, 0i);
        phi_1311_ = (vec2<i32>(_e478).x > 8i);
    }
    let _e483 = phi_1311_;
    if _e483 {
        let _e484 = sampledColor0_;
        tint_1 = _e484.xyz;
        if override_type_6_10 {
            let _e486 = sampledColor1_;
            tint_1 = _e486.xyz;
        }
        let _e488 = sampledColor0_;
        baked_1 = _e488.xyz;
        if override_type_6_11 {
            let _e490 = sampledColor1_;
            baked_1 = _e490.xyz;
        }
        let _e492 = gl_FragCoord_1;
        let _e495 = textureLoad(gtaoMap, vec2<i32>(_e492.xy), 0i);
        let _e496 = tint_1;
        param_18 = _e496;
        let _e497 = baked_1;
        param_19 = _e497;
        param_20 = _e495.xy;
        let _e500 = gl_FragCoord_1[3u];
        param_21 = _e500;
        let _e501 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_18), (&param_19), (&param_20), (&param_21));
        let _e502 = base;
        let _e504 = (_e502.xyz * _e501);
        base[0u] = _e504.x;
        base[1u] = _e504.y;
        base[2u] = _e504.z;
    }
    let _e511 = color0_;
    let _e514 = unnamed.emissionRadiance;
    let _e517 = base;
    let _e519 = (_e517.xyz + (_e511.xyz * _e514.xyz));
    base[0u] = _e519.x;
    base[1u] = _e519.y;
    base[2u] = _e519.z;
    let _e526 = wired_advanced_fog_enabled_u0028_();
    if _e526 {
        let _e527 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e527;
        if override_type_6_12 {
            let _e528 = fogAmount;
            let _e530 = base;
            let _e532 = (_e530.xyz * (1f - _e528));
            base[0u] = _e532.x;
            base[1u] = _e532.y;
            base[2u] = _e532.z;
        } else {
            if override_type_6_13 {
                let _e539 = fogAmount;
                let _e541 = base;
                base = (_e541 * (1f - _e539));
            } else {
                if override_type_6_14 {
                    let _e543 = fogAmount;
                    let _e546 = base[3u];
                    base[3u] = (_e546 * (1f - _e543));
                } else {
                    let _e549 = base;
                    let _e552 = unnamed.advancedFogColorDensity;
                    let _e554 = fogAmount;
                    let _e556 = mix(_e549.xyz, _e552.xyz, vec3(_e554));
                    base[0u] = _e556.x;
                    base[1u] = _e556.y;
                    base[2u] = _e556.z;
                }
            }
        }
    } else {
        if override_type_6_15 {
            let _e563 = base;
            let _e566 = fog[3u];
            let _e568 = (_e563.xyz * (1f - _e566));
            base[0u] = _e568.x;
            base[1u] = _e568.y;
            base[2u] = _e568.z;
        } else {
            if override_type_6_16 {
                let _e575 = base;
                let _e577 = fog[3u];
                base = (_e575 * (1f - _e577));
            } else {
                if override_type_6_17 {
                    let _e581 = base[3u];
                    let _e583 = fog[3u];
                    base[3u] = (_e581 * (1f - _e583));
                } else {
                    let _e587 = base;
                    let _e588 = fog;
                    let _e590 = fog[3u];
                    base = mix(_e587, _e588, vec4(_e590));
                }
            }
        }
    }
    if override_type_6_18 {
        let _e594 = base[3u];
        if (_e594 == 0f) {
            discard;
        }
    } else {
        if override_type_6_19 {
            let _e596 = base;
            let _e598 = base;
            if (dot(_e596.xyz, _e598.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e602 = base;
    out_color = _e602;
    param_22 = 1f;
    let _e603 = base;
    param_23 = _e603;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_22), (&param_23));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
