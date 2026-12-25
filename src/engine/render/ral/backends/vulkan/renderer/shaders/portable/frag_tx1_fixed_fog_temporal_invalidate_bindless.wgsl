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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
    let _e153 = (*sceneColor)[0u];
    let _e155 = (*sceneColor)[1u];
    let _e157 = (*sceneColor)[2u];
    let _e162 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e153, max(_e155, _e157)), 0f, 1f), 0f, 0f, clamp(_e162, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e153 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e153 + 0.5f));
    let _e158 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e160 = fogType;
    let _e163 = fogType;
    return (((_e158 > 0.5f) && (_e160 >= 1i)) && (_e163 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e153 = wired_advanced_fog_enabled_u0028_();
    if !(_e153) {
        return 0f;
    }
    let _e156 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e156, 0.000001f));
    let _e161 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e161 + 0.5f));
    let _e164 = fogType_1;
    if (_e164 == 1i) {
        let _e168 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e168 <= 0f) {
            return 0f;
        }
        let _e170 = viewDepth;
        let _e173 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e170 / _e173), 0f, 1f);
    }
    let _e178 = unnamed.advancedFogColorDensity[3u];
    let _e180 = viewDepth;
    opticalDepth = (max(_e178, 0f) * _e180);
    let _e182 = fogType_1;
    if (_e182 == 2i) {
        let _e184 = opticalDepth;
        return clamp((1f - exp(-(_e184))), 0f, 1f);
    }
    let _e189 = opticalDepth;
    let _e190 = opticalDepth;
    return clamp((1f - exp(-((_e189 * _e190)))), 0f, 1f);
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

    let _e163 = (*hist)[1u];
    let _e164 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e163 * _e164) - 1f))));
    let _e171 = (*hist)[0u];
    raw = clamp(_e171, 0f, 1f);
    let _e173 = raw;
    let _e174 = raw;
    let _e178 = confidence;
    v = mix(1f, (_e173 * (0.35f + (0.65f * _e174))), _e178);
    let _e180 = (*tint);
    c = clamp(_e180, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e182 = c;
    let _e185 = v;
    let _e187 = c;
    let _e191 = v;
    let _e193 = c;
    let _e197 = v;
    bounce = (((((((((_e182 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e185) - (_e187 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e191) + (_e193 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e197);
    let _e199 = (*baked);
    light = dot(_e199, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e201 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e201)));
    let _e205 = weight;
    let _e207 = v;
    let _e209 = v;
    gain = (1f - (((0.72f * _e205) * _e207) * (1f - _e209)));
    let _e213 = gain;
    let _e214 = bounce;
    let _e215 = v;
    let _e218 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e214, vec3(_e215), vec3<f32>(1f, 1f, 1f)), vec3(_e218)) * _e213);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e153 = (*rgb);
    let _e156 = unnamed.worldLightParams[0u];
    boosted = (_e153 * _e156);
    let _e159 = boosted[0u];
    let _e161 = boosted[1u];
    let _e163 = boosted[2u];
    peak = max(_e159, max(_e161, _e163));
    let _e166 = peak;
    if (_e166 > 1f) {
        let _e168 = peak;
        let _e169 = boosted;
        boosted = (_e169 / vec3(_e168));
    }
    let _e172 = boosted;
    return _e172;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e154 = (*c_1);
    (*c_1) = max(_e154, vec3<f32>(0f, 0f, 0f));
    let _e156 = (*c_1);
    cutoff = (_e156 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e158 = (*c_1);
    lo = (_e158 / vec3(12.92f));
    let _e161 = (*c_1);
    hi = pow(((_e161 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e166 = hi;
    let _e167 = lo;
    let _e168 = cutoff;
    return mix(_e166, _e167, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e168));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e156 = (*role);
    let _e158 = (*role);
    let _e163 = unnamed.packed_indices[(_e156 / 4u)][(_e158 % 4u)];
    let _e166 = (*role);
    let _e168 = (*role);
    let _e173 = unnamed.packed_indices[(_e166 / 4u)][(_e168 % 4u)];
    let _e178 = (*uv);
    let _e179 = textureSample(wired_bindless_images[(_e163 & 4095u)], wired_bindless_samplers[((_e173 >> bitcast<u32>(12i)) & 255u)], _e178);
    c_2 = _e179;
    let _e180 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e180))) == 0i) {
        let _e185 = c_2;
        param = _e185.xyz;
        let _e187 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e187.x;
        c_2[1u] = _e187.y;
        c_2[2u] = _e187.z;
    }
    let _e194 = (*slot);
    if (lightmap_slot == (_e194 + 1i)) {
        let _e197 = c_2;
        param_1 = _e197.xyz;
        let _e199 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e199.x;
        c_2[1u] = _e199.y;
        c_2[2u] = _e199.z;
    }
    let _e206 = c_2;
    return _e206;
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

    let _e218 = (*lower);
    lo_1 = _e218.xyz;
    let _e220 = (*upper);
    hi_1 = _e220.xyz;
    let _e222 = (*ray);
    let _e225 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e222)) / max(abs(_e225), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e229 = lo_1;
    let _e230 = (*eye);
    let _e232 = inv;
    a = ((_e229 - _e230) * _e232);
    let _e234 = hi_1;
    let _e235 = (*eye);
    let _e237 = inv;
    b = ((_e234 - _e235) * _e237);
    let _e239 = a;
    let _e240 = b;
    nearT = min(_e239, _e240);
    let _e242 = a;
    let _e243 = b;
    farT = max(_e242, _e243);
    let _e246 = nearT[0u];
    let _e248 = nearT[1u];
    let _e250 = nearT[2u];
    enter = max(0f, max(_e246, max(_e248, _e250)));
    let _e255 = farT[0u];
    let _e257 = farT[1u];
    let _e259 = farT[2u];
    leave = min(1f, min(_e255, min(_e257, _e259)));
    let _e263 = leave;
    let _e264 = enter;
    if (_e263 <= _e264) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e267 = (*lower)[3u];
    let _e269 = scale;
    p = floor((vec4(_e267) / _e269));
    let _e273 = (*upper)[3u];
    let _e275 = scale;
    q = floor((vec4(_e273) / _e275));
    let _e278 = p;
    let _e279 = p;
    p = ((_e278 - (floor((_e279 / vec4(64f))) * 64f)) / vec4(63f));
    let _e287 = q;
    let _e288 = q;
    q = ((_e287 - (floor((_e288 / vec4(64f))) * 64f)) / vec4(63f));
    let _e296 = hi_1;
    let _e297 = lo_1;
    extent = ((_e296 - _e297) + vec3<f32>(0f, 0f, 128f));
    let _e300 = lo_1;
    let _e301 = p;
    let _e303 = extent;
    lightA = (_e300 + (_e301.xyz * _e303));
    let _e306 = lo_1;
    let _e307 = q;
    let _e309 = extent;
    lightB = (_e306 + (_e307.xyz * _e309));
    let _e313 = hi_1[2u];
    let _e315 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e313 - _e315) * 0.4f)));
    let _e320 = (*ray);
    distanceToSurface = max(length(_e320), 0.0001f);
    let _e323 = (*ray);
    let _e324 = distanceToSurface;
    direction = (_e323 / vec3(_e324));
    let _e327 = leave;
    let _e328 = enter;
    strideT = ((_e327 - _e328) * 0.25f);
    let _e331 = distanceToSurface;
    let _e332 = strideT;
    let _e334 = (*extinction);
    stepStops = ((_e331 * _e332) * _e334);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e336 = lo_1;
    let _e337 = (*lamp);
    let _e340 = (*lamp)[3u];
    gridLo = max(_e336, (_e337.xyz - vec3(_e340)));
    let _e344 = hi_1;
    let _e345 = (*lamp);
    let _e348 = (*lamp)[3u];
    gridHi = min(_e344, (_e345.xyz + vec3(_e348)));
    let _e352 = gridHi;
    let _e353 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e352 - _e353), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e357 = i;
        if (_e357 < 4i) {
            let _e359 = (*eye);
            let _e360 = (*ray);
            let _e361 = enter;
            let _e362 = i;
            let _e365 = strideT;
            pos = (_e359 + (_e360 * (_e361 + ((f32(_e362) + 0.5f) * _e365))));
            let _e371 = hi_1[2u];
            let _e373 = pos[2u];
            height = max((_e371 - _e373), 0f);
            let _e376 = pos;
            fold = sin(dot(_e376, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e379 = fold;
            let _e380 = pos;
            let _e382 = fold;
            strata = (_e379 * sin((dot(_e380, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e382)));
            let _e386 = height;
            let _e387 = strata;
            layer = max(0f, (_e386 * (1f + (0.32f * _e387))));
            let _e392 = edge;
            let _e393 = layer;
            let _e395 = height;
            let _e401 = strata;
            density = ((smoothstep(0f, _e392, _e393) * (0.78f + (0.42f * min((_e395 / 64f), 1f)))) * (1f + (0.22f * _e401)));
            let _e405 = transmission;
            let _e406 = stepStops;
            let _e408 = density;
            nextT = (_e405 * exp2((-(_e406) * _e408)));
            let _e412 = lightA;
            let _e413 = pos;
            da = (_e412 - _e413);
            let _e415 = lightB;
            let _e416 = pos;
            db = (_e415 - _e416);
            let _e418 = da;
            let _e419 = da;
            fallA = (16384f / (16384f + dot(_e418, _e419)));
            let _e423 = db;
            let _e424 = db;
            fallB = (16384f / (16384f + dot(_e423, _e424)));
            let _e429 = p[3u];
            let _e430 = fallA;
            let _e432 = direction;
            let _e433 = da;
            let _e436 = fallA;
            let _e443 = q[3u];
            let _e444 = fallB;
            let _e446 = direction;
            let _e447 = db;
            let _e450 = fallB;
            direct = (((_e429 * _e430) * (1f + (((0.65f * dot(_e432, _e433)) * sqrt(_e436)) / 128f))) + ((_e443 * _e444) * (1f + (((0.65f * dot(_e446, _e447)) * sqrt(_e450)) / 128f))));
            let _e458 = p[3u];
            let _e460 = q[3u];
            let _e464 = direct;
            source = ((1f - (0.12f * max(_e458, _e460))) + (1.1f * _e464));
            let _e467 = transmission;
            let _e468 = nextT;
            let _e470 = source;
            let _e472 = scatter;
            scatter = (_e472 + ((_e467 - _e468) * _e470));
            let _e474 = (*lamp);
            let _e476 = pos;
            toLamp = (_e474.xyz - _e476);
            let _e478 = toLamp;
            let _e479 = toLamp;
            d2_ = dot(_e478, _e479);
            let _e482 = (*lamp)[3u];
            let _e483 = (_e482 > 0f);
            phi_679_ = _e483;
            if _e483 {
                let _e484 = d2_;
                let _e486 = (*lamp)[3u];
                let _e488 = (*lamp)[3u];
                phi_679_ = (_e484 < (_e486 * _e488));
            }
            let _e492 = phi_679_;
            if _e492 {
                let _e493 = pos;
                let _e494 = gridLo;
                let _e496 = gridScale;
                uv_1 = clamp((((_e493 - _e494) * _e496) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e500 = uv_1;
                cell = min(floor(_e500), vec3<f32>(6f, 6f, 1f));
                let _e503 = uv_1;
                let _e504 = cell;
                w = (_e503 - _e504);
                let _e507 = cell[0u];
                x = i32(_e507);
                let _e509 = x;
                if (_e509 < 4i) {
                    let _e511 = x;
                    let _e514 = (*maskA)[(_e511 & 3i)];
                    local = _e514;
                } else {
                    let _e515 = x;
                    let _e518 = (*maskB)[(_e515 & 3i)];
                    local = _e518;
                }
                let _e519 = local;
                a0_ = _e519;
                let _e520 = x;
                if (_e520 < 3i) {
                    let _e522 = x;
                    let _e526 = (*maskA)[((_e522 + 1i) & 3i)];
                    local_1 = _e526;
                } else {
                    let _e527 = x;
                    let _e531 = (*maskB)[((_e527 + 1i) & 3i)];
                    local_1 = _e531;
                }
                let _e532 = local_1;
                a1_ = _e532;
                let _e533 = a0_;
                let _e534 = a1_;
                let _e535 = a0_;
                let _e536 = a1_;
                let _e539 = cell[1u];
                let _e542 = cell[2u];
                packedBits = ((vec4<f32>(_e533, _e534, _e535, _e536) * exp2((-(_e539) - (8f * _e542)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e548 = packedBits;
                bits = floor(_e548);
                let _e550 = bits;
                shifted = floor((_e550 * 0.5f));
                let _e553 = bits;
                let _e554 = shifted;
                let _e557 = shifted;
                let _e558 = shifted;
                let _e564 = w[1u];
                vis = mix((_e553 - (_e554 * 2f)), (_e557 - (floor((_e558 * 0.5f)) * 2f)), vec4(_e564));
                let _e567 = vis;
                let _e569 = vis;
                let _e572 = w[0u];
                slices = mix(_e567.xz, _e569.yw, vec2(_e572));
                let _e576 = slices[0u];
                let _e578 = slices[1u];
                let _e580 = w[2u];
                visibility = mix(_e576, _e578, _e580);
                let _e582 = d2_;
                let _e584 = (*lamp)[3u];
                let _e586 = (*lamp)[3u];
                radial = (1f - (_e582 / (_e584 * _e586)));
                let _e590 = direction;
                let _e591 = toLamp;
                let _e593 = d2_;
                mu = (dot(_e590, _e591) / sqrt((_e593 + 64f)));
                let _e597 = mu;
                denom = (1.2025f - (0.9f * _e597));
                let _e600 = denom;
                let _e601 = denom;
                phase = (0.7975f / (_e600 * sqrt(_e601)));
                let _e605 = transmission;
                let _e606 = nextT;
                let _e608 = visibility;
                let _e610 = radial;
                let _e612 = radial;
                let _e614 = phase;
                let _e616 = shaft;
                shaft = (_e616 + (((((_e605 - _e606) * _e608) * _e610) * _e612) * _e614));
            }
            let _e618 = nextT;
            transmission = _e618;
            continue;
        } else {
            break;
        }
        continuing {
            let _e619 = i;
            i = (_e619 + 1i);
        }
    }
    let _e621 = transmission;
    let _e622 = scatter;
    let _e623 = shaft;
    return vec3<f32>(_e621, _e622, _e623);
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
    var param_20: f32;
    var param_21: vec4<f32>;
    var phi_1132_: bool;
    var phi_1207_: bool;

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
    param_10 = 0u;
    let _e262 = frag_tex_coord0_1;
    param_11 = _e262;
    param_12 = 0i;
    let _e263 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e263;
    param_13 = 1u;
    let _e264 = frag_tex_coord1_1;
    param_14 = _e264;
    param_15 = 1i;
    let _e265 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e265;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e270 = sampledColor0_;
    let _e271 = frag_color;
    color0_ = (_e270 * _e271);
    if override_type_6_ {
        let _e273 = sampledColor1_;
        color1_ = _e273;
        let _e274 = color0_;
        let _e276 = color1_;
        let _e278 = (_e274.xyz + _e276.xyz);
        let _e280 = color0_[3u];
        let _e282 = color1_[3u];
        base = vec4<f32>(_e278.x, _e278.y, _e278.z, (_e280 * _e282));
    } else {
        if override_type_6_1 {
            let _e288 = sampledColor1_;
            let _e289 = frag_color;
            color1_1 = (_e288 * _e289);
            let _e291 = color0_;
            let _e293 = color1_1;
            let _e295 = (_e291.xyz + _e293.xyz);
            let _e297 = color0_[3u];
            let _e299 = color1_1[3u];
            base = vec4<f32>(_e295.x, _e295.y, _e295.z, (_e297 * _e299));
        } else {
            let _e305 = sampledColor1_;
            let _e306 = frag_color;
            color1_2 = (_e305 * _e306);
            let _e308 = color0_;
            let _e310 = color1_2;
            let _e312 = (_e308.xyz * _e310.xyz);
            base[0u] = _e312.x;
            base[1u] = _e312.y;
            base[2u] = _e312.z;
            let _e320 = color0_[3u];
            let _e322 = color1_2[3u];
            base[3u] = (_e320 * _e322);
        }
    }
    phi_1132_ = override_type_6_2;
    if override_type_6_2 {
        let _e326 = unnamed.worldLightParams;
        phi_1132_ = any((_e326.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e331 = phi_1132_;
    if _e331 {
        let _e334 = unnamed.worldLightParams[1u];
        wetness = clamp(_e334, 0f, 1f);
        let _e338 = unnamed.worldLightParams[2u];
        frost = clamp(_e338, 0f, 1f);
        let _e340 = base;
        luminance = dot(_e340.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e343 = wetness;
        let _e345 = base;
        let _e347 = (_e345.xyz * mix(1f, 0.82f, _e343));
        base[0u] = _e347.x;
        base[1u] = _e347.y;
        base[2u] = _e347.z;
        let _e354 = base;
        let _e356 = luminance;
        let _e358 = luminance;
        let _e360 = luminance;
        let _e362 = frost;
        let _e365 = mix(_e354.xyz, vec3<f32>((_e356 * 0.88f), (_e358 * 0.94f), _e360), vec3((_e362 * 0.55f)));
        base[0u] = _e365.x;
        base[1u] = _e365.y;
        base[2u] = _e365.z;
    }
    let _e374 = unnamed.materialFactors[0u];
    if (_e374 >= 0f) {
        let _e377 = unnamed.materialBaseColor;
        let _e378 = base;
        base = (_e378 * _e377);
    }
    let _e383 = unnamed.packed_indices[2i][3u];
    let _e385 = ((_e383 != 0u) && override_type_6_3);
    phi_1207_ = _e385;
    if _e385 {
        let _e386 = textureDimensions(gtaoMap, 0i);
        phi_1207_ = (vec2<i32>(_e386).x > 8i);
    }
    let _e391 = phi_1207_;
    if _e391 {
        let _e392 = sampledColor0_;
        tint_1 = _e392.xyz;
        if override_type_6_4 {
            let _e394 = sampledColor1_;
            tint_1 = _e394.xyz;
        }
        let _e396 = sampledColor0_;
        baked_1 = _e396.xyz;
        if override_type_6_5 {
            let _e398 = sampledColor1_;
            baked_1 = _e398.xyz;
        }
        let _e400 = gl_FragCoord_1;
        let _e403 = textureLoad(gtaoMap, vec2<i32>(_e400.xy), 0i);
        let _e404 = tint_1;
        param_16 = _e404;
        let _e405 = baked_1;
        param_17 = _e405;
        param_18 = _e403.xy;
        let _e408 = gl_FragCoord_1[3u];
        param_19 = _e408;
        let _e409 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19));
        let _e410 = base;
        let _e412 = (_e410.xyz * _e409);
        base[0u] = _e412.x;
        base[1u] = _e412.y;
        base[2u] = _e412.z;
    }
    let _e419 = color0_;
    let _e422 = unnamed.emissionRadiance;
    let _e425 = base;
    let _e427 = (_e425.xyz + (_e419.xyz * _e422.xyz));
    base[0u] = _e427.x;
    base[1u] = _e427.y;
    base[2u] = _e427.z;
    let _e434 = wired_advanced_fog_enabled_u0028_();
    if _e434 {
        let _e435 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e435;
        if override_type_6_6 {
            let _e436 = fogAmount;
            let _e438 = base;
            let _e440 = (_e438.xyz * (1f - _e436));
            base[0u] = _e440.x;
            base[1u] = _e440.y;
            base[2u] = _e440.z;
        } else {
            if override_type_6_7 {
                let _e447 = fogAmount;
                let _e449 = base;
                base = (_e449 * (1f - _e447));
            } else {
                if override_type_6_8 {
                    let _e451 = fogAmount;
                    let _e454 = base[3u];
                    base[3u] = (_e454 * (1f - _e451));
                } else {
                    let _e457 = base;
                    let _e460 = unnamed.advancedFogColorDensity;
                    let _e462 = fogAmount;
                    let _e464 = mix(_e457.xyz, _e460.xyz, vec3(_e462));
                    base[0u] = _e464.x;
                    base[1u] = _e464.y;
                    base[2u] = _e464.z;
                }
            }
        }
    } else {
        if override_type_6_9 {
            let _e471 = base;
            let _e474 = fog[3u];
            let _e476 = (_e471.xyz * (1f - _e474));
            base[0u] = _e476.x;
            base[1u] = _e476.y;
            base[2u] = _e476.z;
        } else {
            if override_type_6_10 {
                let _e483 = base;
                let _e485 = fog[3u];
                base = (_e483 * (1f - _e485));
            } else {
                if override_type_6_11 {
                    let _e489 = base[3u];
                    let _e491 = fog[3u];
                    base[3u] = (_e489 * (1f - _e491));
                } else {
                    let _e495 = base;
                    let _e496 = fog;
                    let _e498 = fog[3u];
                    base = mix(_e495, _e496, vec4(_e498));
                }
            }
        }
    }
    if override_type_6_12 {
        let _e502 = base[3u];
        if (_e502 == 0f) {
            discard;
        }
    } else {
        if override_type_6_13 {
            let _e504 = base;
            let _e506 = base;
            if (dot(_e504.xyz, _e506.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e510 = base;
    out_color = _e510;
    param_20 = 1f;
    let _e511 = base;
    param_21 = _e511;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
