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
override override_type_6_12: bool = (lightmap_slot == 3i);
@id(10) override acff: i32 = 0i;
override override_type_6_13: bool = (acff == 1i);
override override_type_6_14: bool = (acff == 2i);
override override_type_6_15: bool = (acff == 3i);
override override_type_6_16: bool = (acff == 1i);
override override_type_6_17: bool = (acff == 2i);
override override_type_6_18: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_19: bool = (discard_mode == 1i);
override override_type_6_20: bool = (discard_mode == 2i);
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
var<private> frag_color2In_1: vec4<f32>;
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
    let _e162 = (*sceneColor)[0u];
    let _e164 = (*sceneColor)[1u];
    let _e166 = (*sceneColor)[2u];
    let _e171 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e162, max(_e164, _e166)), 0f, 1f), 0f, 0f, clamp(_e171, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e162 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e162 + 0.5f));
    let _e167 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e169 = fogType;
    let _e172 = fogType;
    return (((_e167 > 0.5f) && (_e169 >= 1i)) && (_e172 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e162 = wired_advanced_fog_enabled_u0028_();
    if !(_e162) {
        return 0f;
    }
    let _e165 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e165, 0.000001f));
    let _e170 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e170 + 0.5f));
    let _e173 = fogType_1;
    if (_e173 == 1i) {
        let _e177 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e177 <= 0f) {
            return 0f;
        }
        let _e179 = viewDepth;
        let _e182 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e179 / _e182), 0f, 1f);
    }
    let _e187 = unnamed.advancedFogColorDensity[3u];
    let _e189 = viewDepth;
    opticalDepth = (max(_e187, 0f) * _e189);
    let _e191 = fogType_1;
    if (_e191 == 2i) {
        let _e193 = opticalDepth;
        return clamp((1f - exp(-(_e193))), 0f, 1f);
    }
    let _e198 = opticalDepth;
    let _e199 = opticalDepth;
    return clamp((1f - exp(-((_e198 * _e199)))), 0f, 1f);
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

    let _e172 = (*hist)[1u];
    let _e173 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e172 * _e173) - 1f))));
    let _e180 = (*hist)[0u];
    raw = clamp(_e180, 0f, 1f);
    let _e182 = raw;
    let _e183 = raw;
    let _e187 = confidence;
    v = mix(1f, (_e182 * (0.35f + (0.65f * _e183))), _e187);
    let _e189 = (*tint);
    c = clamp(_e189, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e191 = c;
    let _e194 = v;
    let _e196 = c;
    let _e200 = v;
    let _e202 = c;
    let _e206 = v;
    bounce = (((((((((_e191 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e194) - (_e196 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e200) + (_e202 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e206);
    let _e208 = (*baked);
    light = dot(_e208, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e210 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e210)));
    let _e214 = weight;
    let _e216 = v;
    let _e218 = v;
    gain = (1f - (((0.72f * _e214) * _e216) * (1f - _e218)));
    let _e222 = gain;
    let _e223 = bounce;
    let _e224 = v;
    let _e227 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e223, vec3(_e224), vec3<f32>(1f, 1f, 1f)), vec3(_e227)) * _e222);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e162 = (*rgb);
    let _e165 = unnamed.worldLightParams[0u];
    boosted = (_e162 * _e165);
    let _e168 = boosted[0u];
    let _e170 = boosted[1u];
    let _e172 = boosted[2u];
    peak = max(_e168, max(_e170, _e172));
    let _e175 = peak;
    if (_e175 > 1f) {
        let _e177 = peak;
        let _e178 = boosted;
        boosted = (_e178 / vec3(_e177));
    }
    let _e181 = boosted;
    return _e181;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e163 = (*c_1);
    (*c_1) = max(_e163, vec3<f32>(0f, 0f, 0f));
    let _e165 = (*c_1);
    cutoff = (_e165 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e167 = (*c_1);
    lo = (_e167 / vec3(12.92f));
    let _e170 = (*c_1);
    hi = pow(((_e170 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e175 = hi;
    let _e176 = lo;
    let _e177 = cutoff;
    return mix(_e175, _e176, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e177));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e165 = (*role);
    let _e167 = (*role);
    let _e172 = unnamed.packed_indices[(_e165 / 4u)][(_e167 % 4u)];
    let _e175 = (*role);
    let _e177 = (*role);
    let _e182 = unnamed.packed_indices[(_e175 / 4u)][(_e177 % 4u)];
    let _e187 = (*uv);
    let _e188 = textureSample(wired_bindless_images[(_e172 & 4095u)], wired_bindless_samplers[((_e182 >> bitcast<u32>(12i)) & 255u)], _e187);
    c_2 = _e188;
    let _e189 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e189))) == 0i) {
        let _e194 = c_2;
        param = _e194.xyz;
        let _e196 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e196.x;
        c_2[1u] = _e196.y;
        c_2[2u] = _e196.z;
    }
    let _e203 = (*slot);
    if (lightmap_slot == (_e203 + 1i)) {
        let _e206 = c_2;
        param_1 = _e206.xyz;
        let _e208 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e208.x;
        c_2[1u] = _e208.y;
        c_2[2u] = _e208.z;
    }
    let _e215 = c_2;
    return _e215;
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

    let _e227 = (*lower);
    lo_1 = _e227.xyz;
    let _e229 = (*upper);
    hi_1 = _e229.xyz;
    let _e231 = (*ray);
    let _e234 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e231)) / max(abs(_e234), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e238 = lo_1;
    let _e239 = (*eye);
    let _e241 = inv;
    a = ((_e238 - _e239) * _e241);
    let _e243 = hi_1;
    let _e244 = (*eye);
    let _e246 = inv;
    b = ((_e243 - _e244) * _e246);
    let _e248 = a;
    let _e249 = b;
    nearT = min(_e248, _e249);
    let _e251 = a;
    let _e252 = b;
    farT = max(_e251, _e252);
    let _e255 = nearT[0u];
    let _e257 = nearT[1u];
    let _e259 = nearT[2u];
    enter = max(0f, max(_e255, max(_e257, _e259)));
    let _e264 = farT[0u];
    let _e266 = farT[1u];
    let _e268 = farT[2u];
    leave = min(1f, min(_e264, min(_e266, _e268)));
    let _e272 = leave;
    let _e273 = enter;
    if (_e272 <= _e273) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e276 = (*lower)[3u];
    let _e278 = scale;
    p = floor((vec4(_e276) / _e278));
    let _e282 = (*upper)[3u];
    let _e284 = scale;
    q = floor((vec4(_e282) / _e284));
    let _e287 = p;
    let _e288 = p;
    p = ((_e287 - (floor((_e288 / vec4(64f))) * 64f)) / vec4(63f));
    let _e296 = q;
    let _e297 = q;
    q = ((_e296 - (floor((_e297 / vec4(64f))) * 64f)) / vec4(63f));
    let _e305 = hi_1;
    let _e306 = lo_1;
    extent = ((_e305 - _e306) + vec3<f32>(0f, 0f, 128f));
    let _e309 = lo_1;
    let _e310 = p;
    let _e312 = extent;
    lightA = (_e309 + (_e310.xyz * _e312));
    let _e315 = lo_1;
    let _e316 = q;
    let _e318 = extent;
    lightB = (_e315 + (_e316.xyz * _e318));
    let _e322 = hi_1[2u];
    let _e324 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e322 - _e324) * 0.4f)));
    let _e329 = (*ray);
    distanceToSurface = max(length(_e329), 0.0001f);
    let _e332 = (*ray);
    let _e333 = distanceToSurface;
    direction = (_e332 / vec3(_e333));
    let _e336 = leave;
    let _e337 = enter;
    strideT = ((_e336 - _e337) * 0.25f);
    let _e340 = distanceToSurface;
    let _e341 = strideT;
    let _e343 = (*extinction);
    stepStops = ((_e340 * _e341) * _e343);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e345 = lo_1;
    let _e346 = (*lamp);
    let _e349 = (*lamp)[3u];
    gridLo = max(_e345, (_e346.xyz - vec3(_e349)));
    let _e353 = hi_1;
    let _e354 = (*lamp);
    let _e357 = (*lamp)[3u];
    gridHi = min(_e353, (_e354.xyz + vec3(_e357)));
    let _e361 = gridHi;
    let _e362 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e361 - _e362), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e366 = i;
        if (_e366 < 4i) {
            let _e368 = (*eye);
            let _e369 = (*ray);
            let _e370 = enter;
            let _e371 = i;
            let _e374 = strideT;
            pos = (_e368 + (_e369 * (_e370 + ((f32(_e371) + 0.5f) * _e374))));
            let _e380 = hi_1[2u];
            let _e382 = pos[2u];
            height = max((_e380 - _e382), 0f);
            let _e385 = pos;
            fold = sin(dot(_e385, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e388 = fold;
            let _e389 = pos;
            let _e391 = fold;
            strata = (_e388 * sin((dot(_e389, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e391)));
            let _e395 = height;
            let _e396 = strata;
            layer = max(0f, (_e395 * (1f + (0.32f * _e396))));
            let _e401 = edge;
            let _e402 = layer;
            let _e404 = height;
            let _e410 = strata;
            density = ((smoothstep(0f, _e401, _e402) * (0.78f + (0.42f * min((_e404 / 64f), 1f)))) * (1f + (0.22f * _e410)));
            let _e414 = transmission;
            let _e415 = stepStops;
            let _e417 = density;
            nextT = (_e414 * exp2((-(_e415) * _e417)));
            let _e421 = lightA;
            let _e422 = pos;
            da = (_e421 - _e422);
            let _e424 = lightB;
            let _e425 = pos;
            db = (_e424 - _e425);
            let _e427 = da;
            let _e428 = da;
            fallA = (16384f / (16384f + dot(_e427, _e428)));
            let _e432 = db;
            let _e433 = db;
            fallB = (16384f / (16384f + dot(_e432, _e433)));
            let _e438 = p[3u];
            let _e439 = fallA;
            let _e441 = direction;
            let _e442 = da;
            let _e445 = fallA;
            let _e452 = q[3u];
            let _e453 = fallB;
            let _e455 = direction;
            let _e456 = db;
            let _e459 = fallB;
            direct = (((_e438 * _e439) * (1f + (((0.65f * dot(_e441, _e442)) * sqrt(_e445)) / 128f))) + ((_e452 * _e453) * (1f + (((0.65f * dot(_e455, _e456)) * sqrt(_e459)) / 128f))));
            let _e467 = p[3u];
            let _e469 = q[3u];
            let _e473 = direct;
            source = ((1f - (0.12f * max(_e467, _e469))) + (1.1f * _e473));
            let _e476 = transmission;
            let _e477 = nextT;
            let _e479 = source;
            let _e481 = scatter;
            scatter = (_e481 + ((_e476 - _e477) * _e479));
            let _e483 = (*lamp);
            let _e485 = pos;
            toLamp = (_e483.xyz - _e485);
            let _e487 = toLamp;
            let _e488 = toLamp;
            d2_ = dot(_e487, _e488);
            let _e491 = (*lamp)[3u];
            let _e492 = (_e491 > 0f);
            phi_679_ = _e492;
            if _e492 {
                let _e493 = d2_;
                let _e495 = (*lamp)[3u];
                let _e497 = (*lamp)[3u];
                phi_679_ = (_e493 < (_e495 * _e497));
            }
            let _e501 = phi_679_;
            if _e501 {
                let _e502 = pos;
                let _e503 = gridLo;
                let _e505 = gridScale;
                uv_1 = clamp((((_e502 - _e503) * _e505) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e509 = uv_1;
                cell = min(floor(_e509), vec3<f32>(6f, 6f, 1f));
                let _e512 = uv_1;
                let _e513 = cell;
                w = (_e512 - _e513);
                let _e516 = cell[0u];
                x = i32(_e516);
                let _e518 = x;
                if (_e518 < 4i) {
                    let _e520 = x;
                    let _e523 = (*maskA)[(_e520 & 3i)];
                    local = _e523;
                } else {
                    let _e524 = x;
                    let _e527 = (*maskB)[(_e524 & 3i)];
                    local = _e527;
                }
                let _e528 = local;
                a0_ = _e528;
                let _e529 = x;
                if (_e529 < 3i) {
                    let _e531 = x;
                    let _e535 = (*maskA)[((_e531 + 1i) & 3i)];
                    local_1 = _e535;
                } else {
                    let _e536 = x;
                    let _e540 = (*maskB)[((_e536 + 1i) & 3i)];
                    local_1 = _e540;
                }
                let _e541 = local_1;
                a1_ = _e541;
                let _e542 = a0_;
                let _e543 = a1_;
                let _e544 = a0_;
                let _e545 = a1_;
                let _e548 = cell[1u];
                let _e551 = cell[2u];
                packedBits = ((vec4<f32>(_e542, _e543, _e544, _e545) * exp2((-(_e548) - (8f * _e551)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e557 = packedBits;
                bits = floor(_e557);
                let _e559 = bits;
                shifted = floor((_e559 * 0.5f));
                let _e562 = bits;
                let _e563 = shifted;
                let _e566 = shifted;
                let _e567 = shifted;
                let _e573 = w[1u];
                vis = mix((_e562 - (_e563 * 2f)), (_e566 - (floor((_e567 * 0.5f)) * 2f)), vec4(_e573));
                let _e576 = vis;
                let _e578 = vis;
                let _e581 = w[0u];
                slices = mix(_e576.xz, _e578.yw, vec2(_e581));
                let _e585 = slices[0u];
                let _e587 = slices[1u];
                let _e589 = w[2u];
                visibility = mix(_e585, _e587, _e589);
                let _e591 = d2_;
                let _e593 = (*lamp)[3u];
                let _e595 = (*lamp)[3u];
                radial = (1f - (_e591 / (_e593 * _e595)));
                let _e599 = direction;
                let _e600 = toLamp;
                let _e602 = d2_;
                mu = (dot(_e599, _e600) / sqrt((_e602 + 64f)));
                let _e606 = mu;
                denom = (1.2025f - (0.9f * _e606));
                let _e609 = denom;
                let _e610 = denom;
                phase = (0.7975f / (_e609 * sqrt(_e610)));
                let _e614 = transmission;
                let _e615 = nextT;
                let _e617 = visibility;
                let _e619 = radial;
                let _e621 = radial;
                let _e623 = phase;
                let _e625 = shaft;
                shaft = (_e625 + (((((_e614 - _e615) * _e617) * _e619) * _e621) * _e623));
            }
            let _e627 = nextT;
            transmission = _e627;
            continue;
        } else {
            break;
        }
        continuing {
            let _e628 = i;
            i = (_e628 + 1i);
        }
    }
    let _e630 = transmission;
    let _e631 = scatter;
    let _e632 = shaft;
    return vec3<f32>(_e630, _e631, _e632);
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
    var frag_color2_: vec4<f32>;
    var param_12: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var sampledColor1_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor2_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: vec3<f32>;
    var param_24: vec2<f32>;
    var param_25: f32;
    var fogAmount: f32;
    var param_26: f32;
    var param_27: vec4<f32>;
    var phi_1332_: bool;
    var phi_1407_: bool;

    let _e218 = unnamed.fogEyeT[3u];
    if (_e218 > 0f) {
        let _e220 = fog_tex_coord_1;
        let _e222 = unnamed.fogEyeT;
        let _e226 = unnamed.fogEyeT;
        param_2 = _e226.xyz;
        param_3 = (_e220 - _e222.xyz);
        let _e229 = unnamed.fogDistanceVector;
        param_4 = _e229;
        let _e231 = unnamed.fogDepthVector;
        param_5 = _e231;
        let _e234 = unnamed.fogEyeT[3u];
        param_6 = _e234;
        let _e236 = unnamed.fogLamp;
        param_7 = _e236;
        let _e238 = unnamed.fogMaskA;
        param_8 = _e238;
        let _e240 = unnamed.fogMaskB;
        param_9 = _e240;
        let _e241 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e241;
        let _e243 = transfer[0u];
        opacity = (1f - _e243);
        let _e246 = unnamed.fogColor;
        let _e249 = transfer[1u];
        let _e252 = unnamed.fogRgb;
        let _e255 = transfer[2u];
        let _e258 = opacity;
        let _e261 = (((_e246.xyz * _e249) + (_e252.xyz * _e255)) / vec3(max(_e258, 0.000001f)));
        let _e262 = opacity;
        let _e265 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e261.x, _e261.y, _e261.z, (_e262 * _e265));
    } else {
        let _e274 = unnamed.packed_indices[0i][3u];
        let _e280 = unnamed.packed_indices[0i][3u];
        let _e285 = fog_tex_coord_1;
        let _e287 = textureSample(wired_bindless_images[(_e274 & 4095u)], wired_bindless_samplers[((_e280 >> bitcast<u32>(12i)) & 255u)], _e285.xy);
        let _e289 = unnamed.fogColor;
        fog = (_e287 * _e289);
    }
    let _e291 = frag_color0In_1;
    param_10 = _e291.xyz;
    let _e293 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e295 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e293.x, _e293.y, _e293.z, _e295);
    let _e300 = frag_color1In_1;
    param_11 = _e300.xyz;
    let _e302 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e304 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e302.x, _e302.y, _e302.z, _e304);
    let _e309 = frag_color2In_1;
    param_12 = _e309.xyz;
    let _e311 = sRGBToLinear_u0028_vf3_u003b((&param_12));
    let _e313 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e311.x, _e311.y, _e311.z, _e313);
    param_13 = 0u;
    let _e318 = frag_tex_coord0_1;
    param_14 = _e318;
    param_15 = 0i;
    let _e319 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e319;
    param_16 = 1u;
    let _e320 = frag_tex_coord1_1;
    param_17 = _e320;
    param_18 = 1i;
    let _e321 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e321;
    param_19 = 2u;
    let _e322 = frag_tex_coord2_1;
    param_20 = _e322;
    param_21 = 2i;
    let _e323 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor2_ = _e323;
    let _e324 = sampledColor0_;
    let _e325 = frag_color0_;
    color0_ = (_e324 * _e325);
    if override_type_6_2 {
        let _e327 = sampledColor1_;
        let _e328 = frag_color1_;
        color1_ = (_e327 * _e328);
        let _e330 = sampledColor2_;
        let _e331 = frag_color2_;
        color2_ = (_e330 * _e331);
        let _e333 = color0_;
        let _e335 = color1_;
        let _e338 = color2_;
        let _e340 = ((_e333.xyz + _e335.xyz) + _e338.xyz);
        let _e342 = color0_[3u];
        let _e344 = color1_[3u];
        let _e347 = color2_[3u];
        base = vec4<f32>(_e340.x, _e340.y, _e340.z, ((_e342 * _e344) * _e347));
    } else {
        if override_type_6_3 {
            let _e353 = sampledColor1_;
            let _e354 = frag_color1_;
            color1_1 = (_e353 * _e354);
            let _e356 = sampledColor2_;
            let _e357 = frag_color2_;
            color2_1 = (_e356 * _e357);
            let _e360 = color0_[3u];
            let _e361 = color0_;
            color0_ = (_e361 * _e360);
            let _e364 = color1_1[3u];
            let _e365 = color1_1;
            color1_1 = (_e365 * _e364);
            let _e368 = color2_1[3u];
            let _e369 = color2_1;
            color2_1 = (_e369 * _e368);
            let _e371 = color0_;
            let _e373 = color1_1;
            let _e376 = color2_1;
            let _e378 = ((_e371.xyz + _e373.xyz) + _e376.xyz);
            let _e380 = color0_[3u];
            let _e382 = color1_1[3u];
            let _e385 = color2_1[3u];
            base = vec4<f32>(_e378.x, _e378.y, _e378.z, ((_e380 * _e382) * _e385));
        } else {
            if override_type_6_4 {
                let _e391 = sampledColor1_;
                let _e392 = frag_color1_;
                color1_2 = (_e391 * _e392);
                let _e394 = sampledColor2_;
                let _e395 = frag_color2_;
                color2_2 = (_e394 * _e395);
                let _e398 = color0_[3u];
                let _e400 = color0_;
                color0_ = (_e400 * (1f - _e398));
                let _e403 = color1_2[3u];
                let _e405 = color1_2;
                color1_2 = (_e405 * (1f - _e403));
                let _e408 = color2_2[3u];
                let _e410 = color2_2;
                color2_2 = (_e410 * (1f - _e408));
                let _e412 = color0_;
                let _e414 = color1_2;
                let _e417 = color2_2;
                let _e419 = ((_e412.xyz + _e414.xyz) + _e417.xyz);
                let _e421 = color0_[3u];
                let _e423 = color1_2[3u];
                let _e426 = color2_2[3u];
                base = vec4<f32>(_e419.x, _e419.y, _e419.z, ((_e421 * _e423) * _e426));
            } else {
                if override_type_6_5 {
                    let _e432 = sampledColor1_;
                    let _e433 = frag_color1_;
                    color1_3 = (_e432 * _e433);
                    let _e435 = sampledColor2_;
                    let _e436 = frag_color2_;
                    color2_3 = (_e435 * _e436);
                    let _e438 = color0_;
                    let _e439 = color1_3;
                    let _e441 = color1_3[3u];
                    let _e444 = color2_3;
                    let _e446 = color2_3[3u];
                    base = mix(mix(_e438, _e439, vec4(_e441)), _e444, vec4(_e446));
                } else {
                    if override_type_6_6 {
                        let _e449 = sampledColor1_;
                        let _e450 = frag_color1_;
                        color1_4 = (_e449 * _e450);
                        let _e452 = sampledColor2_;
                        let _e453 = frag_color2_;
                        color2_4 = (_e452 * _e453);
                        let _e455 = color2_4;
                        let _e456 = color1_4;
                        let _e457 = color0_;
                        let _e459 = color1_4[3u];
                        let _e463 = color2_4[3u];
                        base = mix(_e455, mix(_e456, _e457, vec4(_e459)), vec4(_e463));
                    } else {
                        if override_type_6_7 {
                            let _e466 = sampledColor1_;
                            let _e467 = frag_color1_;
                            color1_5 = (_e466 * _e467);
                            let _e469 = sampledColor2_;
                            let _e470 = frag_color2_;
                            color2_5 = (_e469 * _e470);
                            let _e472 = color2_5;
                            let _e474 = color2_5[3u];
                            let _e477 = color1_5;
                            let _e479 = color1_5[3u];
                            let _e483 = color0_;
                            base = (((_e472 + vec4(_e474)) * (_e477 + vec4(_e479))) * _e483);
                        } else {
                            let _e485 = sampledColor1_;
                            let _e486 = frag_color1_;
                            color1_6 = (_e485 * _e486);
                            let _e488 = sampledColor2_;
                            let _e489 = frag_color2_;
                            color2_6 = (_e488 * _e489);
                            let _e491 = color0_;
                            let _e493 = color1_6;
                            let _e496 = color2_6;
                            let _e498 = ((_e491.xyz * _e493.xyz) * _e496.xyz);
                            base[0u] = _e498.x;
                            base[1u] = _e498.y;
                            base[2u] = _e498.z;
                            let _e506 = color0_[3u];
                            let _e508 = color1_6[3u];
                            let _e511 = color2_6[3u];
                            base[3u] = ((_e506 * _e508) * _e511);
                        }
                    }
                }
            }
        }
    }
    phi_1332_ = override_type_6_8;
    if override_type_6_8 {
        let _e515 = unnamed.worldLightParams;
        phi_1332_ = any((_e515.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e520 = phi_1332_;
    if _e520 {
        let _e523 = unnamed.worldLightParams[1u];
        wetness = clamp(_e523, 0f, 1f);
        let _e527 = unnamed.worldLightParams[2u];
        frost = clamp(_e527, 0f, 1f);
        let _e529 = base;
        luminance = dot(_e529.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e532 = wetness;
        let _e534 = base;
        let _e536 = (_e534.xyz * mix(1f, 0.82f, _e532));
        base[0u] = _e536.x;
        base[1u] = _e536.y;
        base[2u] = _e536.z;
        let _e543 = base;
        let _e545 = luminance;
        let _e547 = luminance;
        let _e549 = luminance;
        let _e551 = frost;
        let _e554 = mix(_e543.xyz, vec3<f32>((_e545 * 0.88f), (_e547 * 0.94f), _e549), vec3((_e551 * 0.55f)));
        base[0u] = _e554.x;
        base[1u] = _e554.y;
        base[2u] = _e554.z;
    }
    let _e563 = unnamed.materialFactors[0u];
    if (_e563 >= 0f) {
        let _e566 = unnamed.materialBaseColor;
        let _e567 = base;
        base = (_e567 * _e566);
    }
    let _e572 = unnamed.packed_indices[2i][3u];
    let _e574 = ((_e572 != 0u) && override_type_6_9);
    phi_1407_ = _e574;
    if _e574 {
        let _e575 = textureDimensions(gtaoMap, 0i);
        phi_1407_ = (vec2<i32>(_e575).x > 8i);
    }
    let _e580 = phi_1407_;
    if _e580 {
        let _e581 = sampledColor0_;
        tint_1 = _e581.xyz;
        if override_type_6_10 {
            let _e583 = sampledColor1_;
            tint_1 = _e583.xyz;
        }
        let _e585 = sampledColor0_;
        baked_1 = _e585.xyz;
        if override_type_6_11 {
            let _e587 = sampledColor1_;
            baked_1 = _e587.xyz;
        }
        if override_type_6_12 {
            let _e589 = sampledColor2_;
            baked_1 = _e589.xyz;
        }
        let _e591 = gl_FragCoord_1;
        let _e594 = textureLoad(gtaoMap, vec2<i32>(_e591.xy), 0i);
        let _e595 = tint_1;
        param_22 = _e595;
        let _e596 = baked_1;
        param_23 = _e596;
        param_24 = _e594.xy;
        let _e599 = gl_FragCoord_1[3u];
        param_25 = _e599;
        let _e600 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_22), (&param_23), (&param_24), (&param_25));
        let _e601 = base;
        let _e603 = (_e601.xyz * _e600);
        base[0u] = _e603.x;
        base[1u] = _e603.y;
        base[2u] = _e603.z;
    }
    let _e610 = color0_;
    let _e613 = unnamed.emissionRadiance;
    let _e616 = base;
    let _e618 = (_e616.xyz + (_e610.xyz * _e613.xyz));
    base[0u] = _e618.x;
    base[1u] = _e618.y;
    base[2u] = _e618.z;
    let _e625 = wired_advanced_fog_enabled_u0028_();
    if _e625 {
        let _e626 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e626;
        if override_type_6_13 {
            let _e627 = fogAmount;
            let _e629 = base;
            let _e631 = (_e629.xyz * (1f - _e627));
            base[0u] = _e631.x;
            base[1u] = _e631.y;
            base[2u] = _e631.z;
        } else {
            if override_type_6_14 {
                let _e638 = fogAmount;
                let _e640 = base;
                base = (_e640 * (1f - _e638));
            } else {
                if override_type_6_15 {
                    let _e642 = fogAmount;
                    let _e645 = base[3u];
                    base[3u] = (_e645 * (1f - _e642));
                } else {
                    let _e648 = base;
                    let _e651 = unnamed.advancedFogColorDensity;
                    let _e653 = fogAmount;
                    let _e655 = mix(_e648.xyz, _e651.xyz, vec3(_e653));
                    base[0u] = _e655.x;
                    base[1u] = _e655.y;
                    base[2u] = _e655.z;
                }
            }
        }
    } else {
        if override_type_6_16 {
            let _e662 = base;
            let _e665 = fog[3u];
            let _e667 = (_e662.xyz * (1f - _e665));
            base[0u] = _e667.x;
            base[1u] = _e667.y;
            base[2u] = _e667.z;
        } else {
            if override_type_6_17 {
                let _e674 = base;
                let _e676 = fog[3u];
                base = (_e674 * (1f - _e676));
            } else {
                if override_type_6_18 {
                    let _e680 = base[3u];
                    let _e682 = fog[3u];
                    base[3u] = (_e680 * (1f - _e682));
                } else {
                    let _e686 = base;
                    let _e687 = fog;
                    let _e689 = fog[3u];
                    base = mix(_e686, _e687, vec4(_e689));
                }
            }
        }
    }
    if override_type_6_19 {
        let _e693 = base[3u];
        if (_e693 == 0f) {
            discard;
        }
    } else {
        if override_type_6_20 {
            let _e695 = base;
            let _e697 = base;
            if (dot(_e695.xyz, _e697.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e701 = base;
    out_color = _e701;
    param_26 = 1f;
    let _e702 = base;
    param_27 = _e702;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_26), (&param_27));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e25 = out_temporal_velocity;
    let _e26 = out_temporal_validity;
    let _e27 = out_color;
    return FragmentOutput(_e25, _e26, _e27);
}
