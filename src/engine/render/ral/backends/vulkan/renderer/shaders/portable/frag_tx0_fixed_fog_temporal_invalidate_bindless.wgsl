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

@id(0) override alpha_test_func: i32 = 0i;
override override_type_6_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_6_1: bool = (alpha_test_func == 2i);
override override_type_6_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_6_3: bool = (alpha_test_func == 1i);
override override_type_6_4: bool = (alpha_test_func == 2i);
override override_type_6_5: bool = (alpha_test_func == 3i);
override override_type_6_6: bool = (lightmap_slot != 0i);
override override_type_6_7: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_8: bool = (acff == 1i);
override override_type_6_9: bool = (acff == 2i);
override override_type_6_10: bool = (acff == 3i);
override override_type_6_11: bool = (acff == 1i);
override override_type_6_12: bool = (acff == 2i);
override override_type_6_13: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_14: bool = (discard_mode == 1i);
override override_type_6_15: bool = (discard_mode == 2i);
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
    let _e155 = (*sceneColor)[0u];
    let _e157 = (*sceneColor)[1u];
    let _e159 = (*sceneColor)[2u];
    let _e164 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e155, max(_e157, _e159)), 0f, 1f), 0f, 0f, clamp(_e164, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e157 = (*alpha);
        let _e160 = span;
        return clamp((abs((_e157 - alpha_test_value)) / _e160), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e163 = (*alpha);
            return clamp(((alpha_test_value - _e163) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e168 = (*alpha);
                return clamp(((_e168 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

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
    var phi_722_: bool;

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
            phi_722_ = _e485;
            if _e485 {
                let _e486 = d2_;
                let _e488 = (*lamp)[3u];
                let _e490 = (*lamp)[3u];
                phi_722_ = (_e486 < (_e488 * _e490));
            }
            let _e494 = phi_722_;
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
    var sampledColor0_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;
    var param_16: f32;
    var fogAmount: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: vec4<f32>;
    var phi_1135_: bool;
    var phi_1210_: bool;

    let _e185 = unnamed.fogEyeT[3u];
    if (_e185 > 0f) {
        let _e187 = fog_tex_coord_1;
        let _e189 = unnamed.fogEyeT;
        let _e193 = unnamed.fogEyeT;
        param_2 = _e193.xyz;
        param_3 = (_e187 - _e189.xyz);
        let _e196 = unnamed.fogDistanceVector;
        param_4 = _e196;
        let _e198 = unnamed.fogDepthVector;
        param_5 = _e198;
        let _e201 = unnamed.fogEyeT[3u];
        param_6 = _e201;
        let _e203 = unnamed.fogLamp;
        param_7 = _e203;
        let _e205 = unnamed.fogMaskA;
        param_8 = _e205;
        let _e207 = unnamed.fogMaskB;
        param_9 = _e207;
        let _e208 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e208;
        let _e210 = transfer[0u];
        opacity = (1f - _e210);
        let _e213 = unnamed.fogColor;
        let _e216 = transfer[1u];
        let _e219 = unnamed.fogRgb;
        let _e222 = transfer[2u];
        let _e225 = opacity;
        let _e228 = (((_e213.xyz * _e216) + (_e219.xyz * _e222)) / vec3(max(_e225, 0.000001f)));
        let _e229 = opacity;
        let _e232 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e228.x, _e228.y, _e228.z, (_e229 * _e232));
    } else {
        let _e241 = unnamed.packed_indices[0i][3u];
        let _e247 = unnamed.packed_indices[0i][3u];
        let _e252 = fog_tex_coord_1;
        let _e254 = textureSample(wired_bindless_images[(_e241 & 4095u)], wired_bindless_samplers[((_e247 >> bitcast<u32>(12i)) & 255u)], _e252.xy);
        let _e256 = unnamed.fogColor;
        fog = (_e254 * _e256);
    }
    param_10 = 0u;
    let _e258 = frag_tex_coord0_1;
    param_11 = _e258;
    param_12 = 0i;
    let _e259 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e259;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e264 = sampledColor0_;
    let _e265 = frag_color;
    color0_ = (_e264 * _e265);
    let _e267 = color0_;
    base = _e267;
    if override_type_6_3 {
        let _e269 = color0_[3u];
        if (_e269 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e272 = color0_[3u];
            if (_e272 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e275 = color0_[3u];
                if (_e275 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e277 = color0_;
    base = _e277;
    phi_1135_ = override_type_6_6;
    if override_type_6_6 {
        let _e279 = unnamed.worldLightParams;
        phi_1135_ = any((_e279.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e284 = phi_1135_;
    if _e284 {
        let _e287 = unnamed.worldLightParams[1u];
        wetness = clamp(_e287, 0f, 1f);
        let _e291 = unnamed.worldLightParams[2u];
        frost = clamp(_e291, 0f, 1f);
        let _e293 = base;
        luminance = dot(_e293.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e296 = wetness;
        let _e298 = base;
        let _e300 = (_e298.xyz * mix(1f, 0.82f, _e296));
        base[0u] = _e300.x;
        base[1u] = _e300.y;
        base[2u] = _e300.z;
        let _e307 = base;
        let _e309 = luminance;
        let _e311 = luminance;
        let _e313 = luminance;
        let _e315 = frost;
        let _e318 = mix(_e307.xyz, vec3<f32>((_e309 * 0.88f), (_e311 * 0.94f), _e313), vec3((_e315 * 0.55f)));
        base[0u] = _e318.x;
        base[1u] = _e318.y;
        base[2u] = _e318.z;
    }
    let _e327 = unnamed.materialFactors[0u];
    if (_e327 >= 0f) {
        let _e330 = unnamed.materialBaseColor;
        let _e331 = base;
        base = (_e331 * _e330);
    }
    let _e336 = unnamed.packed_indices[2i][3u];
    let _e338 = ((_e336 != 0u) && override_type_6_7);
    phi_1210_ = _e338;
    if _e338 {
        let _e339 = textureDimensions(gtaoMap, 0i);
        phi_1210_ = (vec2<i32>(_e339).x > 8i);
    }
    let _e344 = phi_1210_;
    if _e344 {
        let _e345 = sampledColor0_;
        tint_1 = _e345.xyz;
        let _e347 = sampledColor0_;
        baked_1 = _e347.xyz;
        let _e349 = gl_FragCoord_1;
        let _e352 = textureLoad(gtaoMap, vec2<i32>(_e349.xy), 0i);
        let _e353 = tint_1;
        param_13 = _e353;
        let _e354 = baked_1;
        param_14 = _e354;
        param_15 = _e352.xy;
        let _e357 = gl_FragCoord_1[3u];
        param_16 = _e357;
        let _e358 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
        let _e359 = base;
        let _e361 = (_e359.xyz * _e358);
        base[0u] = _e361.x;
        base[1u] = _e361.y;
        base[2u] = _e361.z;
    }
    let _e368 = color0_;
    let _e371 = unnamed.emissionRadiance;
    let _e374 = base;
    let _e376 = (_e374.xyz + (_e368.xyz * _e371.xyz));
    base[0u] = _e376.x;
    base[1u] = _e376.y;
    base[2u] = _e376.z;
    let _e383 = wired_advanced_fog_enabled_u0028_();
    if _e383 {
        let _e384 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e384;
        if override_type_6_8 {
            let _e385 = fogAmount;
            let _e387 = base;
            let _e389 = (_e387.xyz * (1f - _e385));
            base[0u] = _e389.x;
            base[1u] = _e389.y;
            base[2u] = _e389.z;
        } else {
            if override_type_6_9 {
                let _e396 = fogAmount;
                let _e398 = base;
                base = (_e398 * (1f - _e396));
            } else {
                if override_type_6_10 {
                    let _e400 = fogAmount;
                    let _e403 = base[3u];
                    base[3u] = (_e403 * (1f - _e400));
                } else {
                    let _e406 = base;
                    let _e409 = unnamed.advancedFogColorDensity;
                    let _e411 = fogAmount;
                    let _e413 = mix(_e406.xyz, _e409.xyz, vec3(_e411));
                    base[0u] = _e413.x;
                    base[1u] = _e413.y;
                    base[2u] = _e413.z;
                }
            }
        }
    } else {
        if override_type_6_11 {
            let _e420 = base;
            let _e423 = fog[3u];
            let _e425 = (_e420.xyz * (1f - _e423));
            base[0u] = _e425.x;
            base[1u] = _e425.y;
            base[2u] = _e425.z;
        } else {
            if override_type_6_12 {
                let _e432 = base;
                let _e434 = fog[3u];
                base = (_e432 * (1f - _e434));
            } else {
                if override_type_6_13 {
                    let _e438 = base[3u];
                    let _e440 = fog[3u];
                    base[3u] = (_e438 * (1f - _e440));
                } else {
                    let _e444 = base;
                    let _e445 = fog;
                    let _e447 = fog[3u];
                    base = mix(_e444, _e445, vec4(_e447));
                }
            }
        }
    }
    if override_type_6_14 {
        let _e451 = base[3u];
        if (_e451 == 0f) {
            discard;
        }
    } else {
        if override_type_6_15 {
            let _e453 = base;
            let _e455 = base;
            if (dot(_e453.xyz, _e455.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e459 = base;
    out_color = _e459;
    let _e461 = color0_[3u];
    param_17 = _e461;
    let _e462 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_17));
    param_18 = _e462;
    let _e463 = base;
    param_19 = _e463;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_18), (&param_19));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
