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
override override_type_6_6: bool = (lightmap_slot == 3i);
@id(10) override acff: i32 = 0i;
override override_type_6_7: bool = (acff == 1i);
override override_type_6_8: bool = (acff == 2i);
override override_type_6_9: bool = (acff == 3i);
override override_type_6_10: bool = (acff == 1i);
override override_type_6_11: bool = (acff == 2i);
override override_type_6_12: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_13: bool = (discard_mode == 1i);
override override_type_6_14: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord2_1: vec2<f32>;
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
    let _e154 = (*sceneColor)[0u];
    let _e156 = (*sceneColor)[1u];
    let _e158 = (*sceneColor)[2u];
    let _e163 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e154, max(_e156, _e158)), 0f, 1f), 0f, 0f, clamp(_e163, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e154 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e154 + 0.5f));
    let _e159 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e161 = fogType;
    let _e164 = fogType;
    return (((_e159 > 0.5f) && (_e161 >= 1i)) && (_e164 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e154 = wired_advanced_fog_enabled_u0028_();
    if !(_e154) {
        return 0f;
    }
    let _e157 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e157, 0.000001f));
    let _e162 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e162 + 0.5f));
    let _e165 = fogType_1;
    if (_e165 == 1i) {
        let _e169 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e169 <= 0f) {
            return 0f;
        }
        let _e171 = viewDepth;
        let _e174 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e171 / _e174), 0f, 1f);
    }
    let _e179 = unnamed.advancedFogColorDensity[3u];
    let _e181 = viewDepth;
    opticalDepth = (max(_e179, 0f) * _e181);
    let _e183 = fogType_1;
    if (_e183 == 2i) {
        let _e185 = opticalDepth;
        return clamp((1f - exp(-(_e185))), 0f, 1f);
    }
    let _e190 = opticalDepth;
    let _e191 = opticalDepth;
    return clamp((1f - exp(-((_e190 * _e191)))), 0f, 1f);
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

    let _e164 = (*hist)[1u];
    let _e165 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e164 * _e165) - 1f))));
    let _e172 = (*hist)[0u];
    raw = clamp(_e172, 0f, 1f);
    let _e174 = raw;
    let _e175 = raw;
    let _e179 = confidence;
    v = mix(1f, (_e174 * (0.35f + (0.65f * _e175))), _e179);
    let _e181 = (*tint);
    c = clamp(_e181, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e183 = c;
    let _e186 = v;
    let _e188 = c;
    let _e192 = v;
    let _e194 = c;
    let _e198 = v;
    bounce = (((((((((_e183 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e186) - (_e188 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e192) + (_e194 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e198);
    let _e200 = (*baked);
    light = dot(_e200, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e202 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e202)));
    let _e206 = weight;
    let _e208 = v;
    let _e210 = v;
    gain = (1f - (((0.72f * _e206) * _e208) * (1f - _e210)));
    let _e214 = gain;
    let _e215 = bounce;
    let _e216 = v;
    let _e219 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e215, vec3(_e216), vec3<f32>(1f, 1f, 1f)), vec3(_e219)) * _e214);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e154 = (*rgb);
    let _e157 = unnamed.worldLightParams[0u];
    boosted = (_e154 * _e157);
    let _e160 = boosted[0u];
    let _e162 = boosted[1u];
    let _e164 = boosted[2u];
    peak = max(_e160, max(_e162, _e164));
    let _e167 = peak;
    if (_e167 > 1f) {
        let _e169 = peak;
        let _e170 = boosted;
        boosted = (_e170 / vec3(_e169));
    }
    let _e173 = boosted;
    return _e173;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e155 = (*c_1);
    (*c_1) = max(_e155, vec3<f32>(0f, 0f, 0f));
    let _e157 = (*c_1);
    cutoff = (_e157 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e159 = (*c_1);
    lo = (_e159 / vec3(12.92f));
    let _e162 = (*c_1);
    hi = pow(((_e162 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e167 = hi;
    let _e168 = lo;
    let _e169 = cutoff;
    return mix(_e167, _e168, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e169));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e157 = (*role);
    let _e159 = (*role);
    let _e164 = unnamed.packed_indices[(_e157 / 4u)][(_e159 % 4u)];
    let _e167 = (*role);
    let _e169 = (*role);
    let _e174 = unnamed.packed_indices[(_e167 / 4u)][(_e169 % 4u)];
    let _e179 = (*uv);
    let _e180 = textureSample(wired_bindless_images[(_e164 & 4095u)], wired_bindless_samplers[((_e174 >> bitcast<u32>(12i)) & 255u)], _e179);
    c_2 = _e180;
    let _e181 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e181))) == 0i) {
        let _e186 = c_2;
        param = _e186.xyz;
        let _e188 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e188.x;
        c_2[1u] = _e188.y;
        c_2[2u] = _e188.z;
    }
    let _e195 = (*slot);
    if (lightmap_slot == (_e195 + 1i)) {
        let _e198 = c_2;
        param_1 = _e198.xyz;
        let _e200 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e200.x;
        c_2[1u] = _e200.y;
        c_2[2u] = _e200.z;
    }
    let _e207 = c_2;
    return _e207;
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

    let _e219 = (*lower);
    lo_1 = _e219.xyz;
    let _e221 = (*upper);
    hi_1 = _e221.xyz;
    let _e223 = (*ray);
    let _e226 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e223)) / max(abs(_e226), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e230 = lo_1;
    let _e231 = (*eye);
    let _e233 = inv;
    a = ((_e230 - _e231) * _e233);
    let _e235 = hi_1;
    let _e236 = (*eye);
    let _e238 = inv;
    b = ((_e235 - _e236) * _e238);
    let _e240 = a;
    let _e241 = b;
    nearT = min(_e240, _e241);
    let _e243 = a;
    let _e244 = b;
    farT = max(_e243, _e244);
    let _e247 = nearT[0u];
    let _e249 = nearT[1u];
    let _e251 = nearT[2u];
    enter = max(0f, max(_e247, max(_e249, _e251)));
    let _e256 = farT[0u];
    let _e258 = farT[1u];
    let _e260 = farT[2u];
    leave = min(1f, min(_e256, min(_e258, _e260)));
    let _e264 = leave;
    let _e265 = enter;
    if (_e264 <= _e265) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e268 = (*lower)[3u];
    let _e270 = scale;
    p = floor((vec4(_e268) / _e270));
    let _e274 = (*upper)[3u];
    let _e276 = scale;
    q = floor((vec4(_e274) / _e276));
    let _e279 = p;
    let _e280 = p;
    p = ((_e279 - (floor((_e280 / vec4(64f))) * 64f)) / vec4(63f));
    let _e288 = q;
    let _e289 = q;
    q = ((_e288 - (floor((_e289 / vec4(64f))) * 64f)) / vec4(63f));
    let _e297 = hi_1;
    let _e298 = lo_1;
    extent = ((_e297 - _e298) + vec3<f32>(0f, 0f, 128f));
    let _e301 = lo_1;
    let _e302 = p;
    let _e304 = extent;
    lightA = (_e301 + (_e302.xyz * _e304));
    let _e307 = lo_1;
    let _e308 = q;
    let _e310 = extent;
    lightB = (_e307 + (_e308.xyz * _e310));
    let _e314 = hi_1[2u];
    let _e316 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e314 - _e316) * 0.4f)));
    let _e321 = (*ray);
    distanceToSurface = max(length(_e321), 0.0001f);
    let _e324 = (*ray);
    let _e325 = distanceToSurface;
    direction = (_e324 / vec3(_e325));
    let _e328 = leave;
    let _e329 = enter;
    strideT = ((_e328 - _e329) * 0.25f);
    let _e332 = distanceToSurface;
    let _e333 = strideT;
    let _e335 = (*extinction);
    stepStops = ((_e332 * _e333) * _e335);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e337 = lo_1;
    let _e338 = (*lamp);
    let _e341 = (*lamp)[3u];
    gridLo = max(_e337, (_e338.xyz - vec3(_e341)));
    let _e345 = hi_1;
    let _e346 = (*lamp);
    let _e349 = (*lamp)[3u];
    gridHi = min(_e345, (_e346.xyz + vec3(_e349)));
    let _e353 = gridHi;
    let _e354 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e353 - _e354), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e358 = i;
        if (_e358 < 4i) {
            let _e360 = (*eye);
            let _e361 = (*ray);
            let _e362 = enter;
            let _e363 = i;
            let _e366 = strideT;
            pos = (_e360 + (_e361 * (_e362 + ((f32(_e363) + 0.5f) * _e366))));
            let _e372 = hi_1[2u];
            let _e374 = pos[2u];
            height = max((_e372 - _e374), 0f);
            let _e377 = pos;
            fold = sin(dot(_e377, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e380 = fold;
            let _e381 = pos;
            let _e383 = fold;
            strata = (_e380 * sin((dot(_e381, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e383)));
            let _e387 = height;
            let _e388 = strata;
            layer = max(0f, (_e387 * (1f + (0.32f * _e388))));
            let _e393 = edge;
            let _e394 = layer;
            let _e396 = height;
            let _e402 = strata;
            density = ((smoothstep(0f, _e393, _e394) * (0.78f + (0.42f * min((_e396 / 64f), 1f)))) * (1f + (0.22f * _e402)));
            let _e406 = transmission;
            let _e407 = stepStops;
            let _e409 = density;
            nextT = (_e406 * exp2((-(_e407) * _e409)));
            let _e413 = lightA;
            let _e414 = pos;
            da = (_e413 - _e414);
            let _e416 = lightB;
            let _e417 = pos;
            db = (_e416 - _e417);
            let _e419 = da;
            let _e420 = da;
            fallA = (16384f / (16384f + dot(_e419, _e420)));
            let _e424 = db;
            let _e425 = db;
            fallB = (16384f / (16384f + dot(_e424, _e425)));
            let _e430 = p[3u];
            let _e431 = fallA;
            let _e433 = direction;
            let _e434 = da;
            let _e437 = fallA;
            let _e444 = q[3u];
            let _e445 = fallB;
            let _e447 = direction;
            let _e448 = db;
            let _e451 = fallB;
            direct = (((_e430 * _e431) * (1f + (((0.65f * dot(_e433, _e434)) * sqrt(_e437)) / 128f))) + ((_e444 * _e445) * (1f + (((0.65f * dot(_e447, _e448)) * sqrt(_e451)) / 128f))));
            let _e459 = p[3u];
            let _e461 = q[3u];
            let _e465 = direct;
            source = ((1f - (0.12f * max(_e459, _e461))) + (1.1f * _e465));
            let _e468 = transmission;
            let _e469 = nextT;
            let _e471 = source;
            let _e473 = scatter;
            scatter = (_e473 + ((_e468 - _e469) * _e471));
            let _e475 = (*lamp);
            let _e477 = pos;
            toLamp = (_e475.xyz - _e477);
            let _e479 = toLamp;
            let _e480 = toLamp;
            d2_ = dot(_e479, _e480);
            let _e483 = (*lamp)[3u];
            let _e484 = (_e483 > 0f);
            phi_679_ = _e484;
            if _e484 {
                let _e485 = d2_;
                let _e487 = (*lamp)[3u];
                let _e489 = (*lamp)[3u];
                phi_679_ = (_e485 < (_e487 * _e489));
            }
            let _e493 = phi_679_;
            if _e493 {
                let _e494 = pos;
                let _e495 = gridLo;
                let _e497 = gridScale;
                uv_1 = clamp((((_e494 - _e495) * _e497) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e501 = uv_1;
                cell = min(floor(_e501), vec3<f32>(6f, 6f, 1f));
                let _e504 = uv_1;
                let _e505 = cell;
                w = (_e504 - _e505);
                let _e508 = cell[0u];
                x = i32(_e508);
                let _e510 = x;
                if (_e510 < 4i) {
                    let _e512 = x;
                    let _e515 = (*maskA)[(_e512 & 3i)];
                    local = _e515;
                } else {
                    let _e516 = x;
                    let _e519 = (*maskB)[(_e516 & 3i)];
                    local = _e519;
                }
                let _e520 = local;
                a0_ = _e520;
                let _e521 = x;
                if (_e521 < 3i) {
                    let _e523 = x;
                    let _e527 = (*maskA)[((_e523 + 1i) & 3i)];
                    local_1 = _e527;
                } else {
                    let _e528 = x;
                    let _e532 = (*maskB)[((_e528 + 1i) & 3i)];
                    local_1 = _e532;
                }
                let _e533 = local_1;
                a1_ = _e533;
                let _e534 = a0_;
                let _e535 = a1_;
                let _e536 = a0_;
                let _e537 = a1_;
                let _e540 = cell[1u];
                let _e543 = cell[2u];
                packedBits = ((vec4<f32>(_e534, _e535, _e536, _e537) * exp2((-(_e540) - (8f * _e543)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e549 = packedBits;
                bits = floor(_e549);
                let _e551 = bits;
                shifted = floor((_e551 * 0.5f));
                let _e554 = bits;
                let _e555 = shifted;
                let _e558 = shifted;
                let _e559 = shifted;
                let _e565 = w[1u];
                vis = mix((_e554 - (_e555 * 2f)), (_e558 - (floor((_e559 * 0.5f)) * 2f)), vec4(_e565));
                let _e568 = vis;
                let _e570 = vis;
                let _e573 = w[0u];
                slices = mix(_e568.xz, _e570.yw, vec2(_e573));
                let _e577 = slices[0u];
                let _e579 = slices[1u];
                let _e581 = w[2u];
                visibility = mix(_e577, _e579, _e581);
                let _e583 = d2_;
                let _e585 = (*lamp)[3u];
                let _e587 = (*lamp)[3u];
                radial = (1f - (_e583 / (_e585 * _e587)));
                let _e591 = direction;
                let _e592 = toLamp;
                let _e594 = d2_;
                mu = (dot(_e591, _e592) / sqrt((_e594 + 64f)));
                let _e598 = mu;
                denom = (1.2025f - (0.9f * _e598));
                let _e601 = denom;
                let _e602 = denom;
                phase = (0.7975f / (_e601 * sqrt(_e602)));
                let _e606 = transmission;
                let _e607 = nextT;
                let _e609 = visibility;
                let _e611 = radial;
                let _e613 = radial;
                let _e615 = phase;
                let _e617 = shaft;
                shaft = (_e617 + (((((_e606 - _e607) * _e609) * _e611) * _e613) * _e615));
            }
            let _e619 = nextT;
            transmission = _e619;
            continue;
        } else {
            break;
        }
        continuing {
            let _e620 = i;
            i = (_e620 + 1i);
        }
    }
    let _e622 = transmission;
    let _e623 = scatter;
    let _e624 = shaft;
    return vec3<f32>(_e622, _e623, _e624);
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
    var sampledColor2_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_20: vec3<f32>;
    var param_21: vec3<f32>;
    var param_22: vec2<f32>;
    var param_23: f32;
    var fogAmount: f32;
    var param_24: f32;
    var param_25: vec4<f32>;
    var phi_1168_: bool;
    var phi_1243_: bool;

    let _e198 = unnamed.fogEyeT[3u];
    if (_e198 > 0f) {
        let _e200 = fog_tex_coord_1;
        let _e202 = unnamed.fogEyeT;
        let _e206 = unnamed.fogEyeT;
        param_2 = _e206.xyz;
        param_3 = (_e200 - _e202.xyz);
        let _e209 = unnamed.fogDistanceVector;
        param_4 = _e209;
        let _e211 = unnamed.fogDepthVector;
        param_5 = _e211;
        let _e214 = unnamed.fogEyeT[3u];
        param_6 = _e214;
        let _e216 = unnamed.fogLamp;
        param_7 = _e216;
        let _e218 = unnamed.fogMaskA;
        param_8 = _e218;
        let _e220 = unnamed.fogMaskB;
        param_9 = _e220;
        let _e221 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e221;
        let _e223 = transfer[0u];
        opacity = (1f - _e223);
        let _e226 = unnamed.fogColor;
        let _e229 = transfer[1u];
        let _e232 = unnamed.fogRgb;
        let _e235 = transfer[2u];
        let _e238 = opacity;
        let _e241 = (((_e226.xyz * _e229) + (_e232.xyz * _e235)) / vec3(max(_e238, 0.000001f)));
        let _e242 = opacity;
        let _e245 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e241.x, _e241.y, _e241.z, (_e242 * _e245));
    } else {
        let _e254 = unnamed.packed_indices[0i][3u];
        let _e260 = unnamed.packed_indices[0i][3u];
        let _e265 = fog_tex_coord_1;
        let _e267 = textureSample(wired_bindless_images[(_e254 & 4095u)], wired_bindless_samplers[((_e260 >> bitcast<u32>(12i)) & 255u)], _e265.xy);
        let _e269 = unnamed.fogColor;
        fog = (_e267 * _e269);
    }
    let _e271 = frag_color0In_1;
    param_10 = _e271.xyz;
    let _e273 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e275 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e273.x, _e273.y, _e273.z, _e275);
    param_11 = 0u;
    let _e280 = frag_tex_coord0_1;
    param_12 = _e280;
    param_13 = 0i;
    let _e281 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e281;
    param_14 = 1u;
    let _e282 = frag_tex_coord1_1;
    param_15 = _e282;
    param_16 = 1i;
    let _e283 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e283;
    param_17 = 2u;
    let _e284 = frag_tex_coord2_1;
    param_18 = _e284;
    param_19 = 2i;
    let _e285 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor2_ = _e285;
    let _e286 = sampledColor0_;
    let _e287 = frag_color0_;
    color0_ = (_e286 * _e287);
    if override_type_6_ {
        let _e289 = sampledColor1_;
        color1_ = _e289;
        let _e290 = sampledColor2_;
        color2_ = _e290;
        let _e291 = color0_;
        let _e293 = color1_;
        let _e296 = color2_;
        let _e298 = ((_e291.xyz + _e293.xyz) + _e296.xyz);
        let _e300 = color0_[3u];
        let _e302 = color1_[3u];
        let _e305 = color2_[3u];
        base = vec4<f32>(_e298.x, _e298.y, _e298.z, ((_e300 * _e302) * _e305));
    } else {
        if override_type_6_1 {
            let _e311 = sampledColor1_;
            let _e312 = frag_color0_;
            color1_1 = (_e311 * _e312);
            let _e314 = sampledColor2_;
            let _e315 = frag_color0_;
            color2_1 = (_e314 * _e315);
            let _e317 = color0_;
            let _e319 = color1_1;
            let _e322 = color2_1;
            let _e324 = ((_e317.xyz + _e319.xyz) + _e322.xyz);
            let _e326 = color0_[3u];
            let _e328 = color1_1[3u];
            let _e331 = color2_1[3u];
            base = vec4<f32>(_e324.x, _e324.y, _e324.z, ((_e326 * _e328) * _e331));
        } else {
            let _e337 = sampledColor1_;
            color1_2 = _e337;
            let _e338 = sampledColor2_;
            color2_2 = _e338;
            let _e339 = color0_;
            let _e341 = color1_2;
            let _e344 = color2_2;
            let _e346 = ((_e339.xyz * _e341.xyz) * _e344.xyz);
            base[0u] = _e346.x;
            base[1u] = _e346.y;
            base[2u] = _e346.z;
            let _e354 = color0_[3u];
            let _e356 = color1_2[3u];
            let _e359 = color2_2[3u];
            base[3u] = ((_e354 * _e356) * _e359);
        }
    }
    phi_1168_ = override_type_6_2;
    if override_type_6_2 {
        let _e363 = unnamed.worldLightParams;
        phi_1168_ = any((_e363.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e368 = phi_1168_;
    if _e368 {
        let _e371 = unnamed.worldLightParams[1u];
        wetness = clamp(_e371, 0f, 1f);
        let _e375 = unnamed.worldLightParams[2u];
        frost = clamp(_e375, 0f, 1f);
        let _e377 = base;
        luminance = dot(_e377.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e380 = wetness;
        let _e382 = base;
        let _e384 = (_e382.xyz * mix(1f, 0.82f, _e380));
        base[0u] = _e384.x;
        base[1u] = _e384.y;
        base[2u] = _e384.z;
        let _e391 = base;
        let _e393 = luminance;
        let _e395 = luminance;
        let _e397 = luminance;
        let _e399 = frost;
        let _e402 = mix(_e391.xyz, vec3<f32>((_e393 * 0.88f), (_e395 * 0.94f), _e397), vec3((_e399 * 0.55f)));
        base[0u] = _e402.x;
        base[1u] = _e402.y;
        base[2u] = _e402.z;
    }
    let _e411 = unnamed.materialFactors[0u];
    if (_e411 >= 0f) {
        let _e414 = unnamed.materialBaseColor;
        let _e415 = base;
        base = (_e415 * _e414);
    }
    let _e420 = unnamed.packed_indices[2i][3u];
    let _e422 = ((_e420 != 0u) && override_type_6_3);
    phi_1243_ = _e422;
    if _e422 {
        let _e423 = textureDimensions(gtaoMap, 0i);
        phi_1243_ = (vec2<i32>(_e423).x > 8i);
    }
    let _e428 = phi_1243_;
    if _e428 {
        let _e429 = sampledColor0_;
        tint_1 = _e429.xyz;
        if override_type_6_4 {
            let _e431 = sampledColor1_;
            tint_1 = _e431.xyz;
        }
        let _e433 = sampledColor0_;
        baked_1 = _e433.xyz;
        if override_type_6_5 {
            let _e435 = sampledColor1_;
            baked_1 = _e435.xyz;
        }
        if override_type_6_6 {
            let _e437 = sampledColor2_;
            baked_1 = _e437.xyz;
        }
        let _e439 = gl_FragCoord_1;
        let _e442 = textureLoad(gtaoMap, vec2<i32>(_e439.xy), 0i);
        let _e443 = tint_1;
        param_20 = _e443;
        let _e444 = baked_1;
        param_21 = _e444;
        param_22 = _e442.xy;
        let _e447 = gl_FragCoord_1[3u];
        param_23 = _e447;
        let _e448 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_20), (&param_21), (&param_22), (&param_23));
        let _e449 = base;
        let _e451 = (_e449.xyz * _e448);
        base[0u] = _e451.x;
        base[1u] = _e451.y;
        base[2u] = _e451.z;
    }
    let _e458 = color0_;
    let _e461 = unnamed.emissionRadiance;
    let _e464 = base;
    let _e466 = (_e464.xyz + (_e458.xyz * _e461.xyz));
    base[0u] = _e466.x;
    base[1u] = _e466.y;
    base[2u] = _e466.z;
    let _e473 = wired_advanced_fog_enabled_u0028_();
    if _e473 {
        let _e474 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e474;
        if override_type_6_7 {
            let _e475 = fogAmount;
            let _e477 = base;
            let _e479 = (_e477.xyz * (1f - _e475));
            base[0u] = _e479.x;
            base[1u] = _e479.y;
            base[2u] = _e479.z;
        } else {
            if override_type_6_8 {
                let _e486 = fogAmount;
                let _e488 = base;
                base = (_e488 * (1f - _e486));
            } else {
                if override_type_6_9 {
                    let _e490 = fogAmount;
                    let _e493 = base[3u];
                    base[3u] = (_e493 * (1f - _e490));
                } else {
                    let _e496 = base;
                    let _e499 = unnamed.advancedFogColorDensity;
                    let _e501 = fogAmount;
                    let _e503 = mix(_e496.xyz, _e499.xyz, vec3(_e501));
                    base[0u] = _e503.x;
                    base[1u] = _e503.y;
                    base[2u] = _e503.z;
                }
            }
        }
    } else {
        if override_type_6_10 {
            let _e510 = base;
            let _e513 = fog[3u];
            let _e515 = (_e510.xyz * (1f - _e513));
            base[0u] = _e515.x;
            base[1u] = _e515.y;
            base[2u] = _e515.z;
        } else {
            if override_type_6_11 {
                let _e522 = base;
                let _e524 = fog[3u];
                base = (_e522 * (1f - _e524));
            } else {
                if override_type_6_12 {
                    let _e528 = base[3u];
                    let _e530 = fog[3u];
                    base[3u] = (_e528 * (1f - _e530));
                } else {
                    let _e534 = base;
                    let _e535 = fog;
                    let _e537 = fog[3u];
                    base = mix(_e534, _e535, vec4(_e537));
                }
            }
        }
    }
    if override_type_6_13 {
        let _e541 = base[3u];
        if (_e541 == 0f) {
            discard;
        }
    } else {
        if override_type_6_14 {
            let _e543 = base;
            let _e545 = base;
            if (dot(_e543.xyz, _e545.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e549 = base;
    out_color = _e549;
    param_24 = 1f;
    let _e550 = base;
    param_25 = _e550;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_24), (&param_25));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
