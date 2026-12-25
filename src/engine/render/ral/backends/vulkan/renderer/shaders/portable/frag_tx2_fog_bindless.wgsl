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
override override_type_3_2: bool = (lightmap_slot != 0i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot == 1i);
override override_type_3_5: bool = (lightmap_slot == 2i);
override override_type_3_6: bool = (lightmap_slot == 3i);
@id(10) override acff: i32 = 0i;
override override_type_3_7: bool = (acff == 1i);
override override_type_3_8: bool = (acff == 2i);
override override_type_3_9: bool = (acff == 3i);
override override_type_3_10: bool = (acff == 1i);
override override_type_3_11: bool = (acff == 2i);
override override_type_3_12: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_13: bool = (discard_mode == 1i);
override override_type_3_14: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e147 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e147 + 0.5f));
    let _e152 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e154 = fogType;
    let _e157 = fogType;
    return (((_e152 > 0.5f) && (_e154 >= 1i)) && (_e157 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e147 = wired_advanced_fog_enabled_u0028_();
    if !(_e147) {
        return 0f;
    }
    let _e150 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e150, 0.000001f));
    let _e155 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e155 + 0.5f));
    let _e158 = fogType_1;
    if (_e158 == 1i) {
        let _e162 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e162 <= 0f) {
            return 0f;
        }
        let _e164 = viewDepth;
        let _e167 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e164 / _e167), 0f, 1f);
    }
    let _e172 = unnamed.advancedFogColorDensity[3u];
    let _e174 = viewDepth;
    opticalDepth = (max(_e172, 0f) * _e174);
    let _e176 = fogType_1;
    if (_e176 == 2i) {
        let _e178 = opticalDepth;
        return clamp((1f - exp(-(_e178))), 0f, 1f);
    }
    let _e183 = opticalDepth;
    let _e184 = opticalDepth;
    return clamp((1f - exp(-((_e183 * _e184)))), 0f, 1f);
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

    let _e157 = (*hist)[1u];
    let _e158 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e157 * _e158) - 1f))));
    let _e165 = (*hist)[0u];
    raw = clamp(_e165, 0f, 1f);
    let _e167 = raw;
    let _e168 = raw;
    let _e172 = confidence;
    v = mix(1f, (_e167 * (0.35f + (0.65f * _e168))), _e172);
    let _e174 = (*tint);
    c = clamp(_e174, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e176 = c;
    let _e179 = v;
    let _e181 = c;
    let _e185 = v;
    let _e187 = c;
    let _e191 = v;
    bounce = (((((((((_e176 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e179) - (_e181 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e185) + (_e187 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e191);
    let _e193 = (*baked);
    light = dot(_e193, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e195 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e195)));
    let _e199 = weight;
    let _e201 = v;
    let _e203 = v;
    gain = (1f - (((0.72f * _e199) * _e201) * (1f - _e203)));
    let _e207 = gain;
    let _e208 = bounce;
    let _e209 = v;
    let _e212 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e208, vec3(_e209), vec3<f32>(1f, 1f, 1f)), vec3(_e212)) * _e207);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e147 = (*rgb);
    let _e150 = unnamed.worldLightParams[0u];
    boosted = (_e147 * _e150);
    let _e153 = boosted[0u];
    let _e155 = boosted[1u];
    let _e157 = boosted[2u];
    peak = max(_e153, max(_e155, _e157));
    let _e160 = peak;
    if (_e160 > 1f) {
        let _e162 = peak;
        let _e163 = boosted;
        boosted = (_e163 / vec3(_e162));
    }
    let _e166 = boosted;
    return _e166;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e148 = (*c_1);
    (*c_1) = max(_e148, vec3<f32>(0f, 0f, 0f));
    let _e150 = (*c_1);
    cutoff = (_e150 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e152 = (*c_1);
    lo = (_e152 / vec3(12.92f));
    let _e155 = (*c_1);
    hi = pow(((_e155 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e160 = hi;
    let _e161 = lo;
    let _e162 = cutoff;
    return mix(_e160, _e161, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e162));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e150 = (*role);
    let _e152 = (*role);
    let _e157 = unnamed.packed_indices[(_e150 / 4u)][(_e152 % 4u)];
    let _e160 = (*role);
    let _e162 = (*role);
    let _e167 = unnamed.packed_indices[(_e160 / 4u)][(_e162 % 4u)];
    let _e172 = (*uv);
    let _e173 = textureSample(wired_bindless_images[(_e157 & 4095u)], wired_bindless_samplers[((_e167 >> bitcast<u32>(12i)) & 255u)], _e172);
    c_2 = _e173;
    let _e174 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e174))) == 0i) {
        let _e179 = c_2;
        param = _e179.xyz;
        let _e181 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e181.x;
        c_2[1u] = _e181.y;
        c_2[2u] = _e181.z;
    }
    let _e188 = (*slot);
    if (lightmap_slot == (_e188 + 1i)) {
        let _e191 = c_2;
        param_1 = _e191.xyz;
        let _e193 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e193.x;
        c_2[1u] = _e193.y;
        c_2[2u] = _e193.z;
    }
    let _e200 = c_2;
    return _e200;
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

    let _e212 = (*lower);
    lo_1 = _e212.xyz;
    let _e214 = (*upper);
    hi_1 = _e214.xyz;
    let _e216 = (*ray);
    let _e219 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e216)) / max(abs(_e219), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e223 = lo_1;
    let _e224 = (*eye);
    let _e226 = inv;
    a = ((_e223 - _e224) * _e226);
    let _e228 = hi_1;
    let _e229 = (*eye);
    let _e231 = inv;
    b = ((_e228 - _e229) * _e231);
    let _e233 = a;
    let _e234 = b;
    nearT = min(_e233, _e234);
    let _e236 = a;
    let _e237 = b;
    farT = max(_e236, _e237);
    let _e240 = nearT[0u];
    let _e242 = nearT[1u];
    let _e244 = nearT[2u];
    enter = max(0f, max(_e240, max(_e242, _e244)));
    let _e249 = farT[0u];
    let _e251 = farT[1u];
    let _e253 = farT[2u];
    leave = min(1f, min(_e249, min(_e251, _e253)));
    let _e257 = leave;
    let _e258 = enter;
    if (_e257 <= _e258) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e261 = (*lower)[3u];
    let _e263 = scale;
    p = floor((vec4(_e261) / _e263));
    let _e267 = (*upper)[3u];
    let _e269 = scale;
    q = floor((vec4(_e267) / _e269));
    let _e272 = p;
    let _e273 = p;
    p = ((_e272 - (floor((_e273 / vec4(64f))) * 64f)) / vec4(63f));
    let _e281 = q;
    let _e282 = q;
    q = ((_e281 - (floor((_e282 / vec4(64f))) * 64f)) / vec4(63f));
    let _e290 = hi_1;
    let _e291 = lo_1;
    extent = ((_e290 - _e291) + vec3<f32>(0f, 0f, 128f));
    let _e294 = lo_1;
    let _e295 = p;
    let _e297 = extent;
    lightA = (_e294 + (_e295.xyz * _e297));
    let _e300 = lo_1;
    let _e301 = q;
    let _e303 = extent;
    lightB = (_e300 + (_e301.xyz * _e303));
    let _e307 = hi_1[2u];
    let _e309 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e307 - _e309) * 0.4f)));
    let _e314 = (*ray);
    distanceToSurface = max(length(_e314), 0.0001f);
    let _e317 = (*ray);
    let _e318 = distanceToSurface;
    direction = (_e317 / vec3(_e318));
    let _e321 = leave;
    let _e322 = enter;
    strideT = ((_e321 - _e322) * 0.25f);
    let _e325 = distanceToSurface;
    let _e326 = strideT;
    let _e328 = (*extinction);
    stepStops = ((_e325 * _e326) * _e328);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e330 = lo_1;
    let _e331 = (*lamp);
    let _e334 = (*lamp)[3u];
    gridLo = max(_e330, (_e331.xyz - vec3(_e334)));
    let _e338 = hi_1;
    let _e339 = (*lamp);
    let _e342 = (*lamp)[3u];
    gridHi = min(_e338, (_e339.xyz + vec3(_e342)));
    let _e346 = gridHi;
    let _e347 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e346 - _e347), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e351 = i;
        if (_e351 < 4i) {
            let _e353 = (*eye);
            let _e354 = (*ray);
            let _e355 = enter;
            let _e356 = i;
            let _e359 = strideT;
            pos = (_e353 + (_e354 * (_e355 + ((f32(_e356) + 0.5f) * _e359))));
            let _e365 = hi_1[2u];
            let _e367 = pos[2u];
            height = max((_e365 - _e367), 0f);
            let _e370 = pos;
            fold = sin(dot(_e370, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e373 = fold;
            let _e374 = pos;
            let _e376 = fold;
            strata = (_e373 * sin((dot(_e374, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e376)));
            let _e380 = height;
            let _e381 = strata;
            layer = max(0f, (_e380 * (1f + (0.32f * _e381))));
            let _e386 = edge;
            let _e387 = layer;
            let _e389 = height;
            let _e395 = strata;
            density = ((smoothstep(0f, _e386, _e387) * (0.78f + (0.42f * min((_e389 / 64f), 1f)))) * (1f + (0.22f * _e395)));
            let _e399 = transmission;
            let _e400 = stepStops;
            let _e402 = density;
            nextT = (_e399 * exp2((-(_e400) * _e402)));
            let _e406 = lightA;
            let _e407 = pos;
            da = (_e406 - _e407);
            let _e409 = lightB;
            let _e410 = pos;
            db = (_e409 - _e410);
            let _e412 = da;
            let _e413 = da;
            fallA = (16384f / (16384f + dot(_e412, _e413)));
            let _e417 = db;
            let _e418 = db;
            fallB = (16384f / (16384f + dot(_e417, _e418)));
            let _e423 = p[3u];
            let _e424 = fallA;
            let _e426 = direction;
            let _e427 = da;
            let _e430 = fallA;
            let _e437 = q[3u];
            let _e438 = fallB;
            let _e440 = direction;
            let _e441 = db;
            let _e444 = fallB;
            direct = (((_e423 * _e424) * (1f + (((0.65f * dot(_e426, _e427)) * sqrt(_e430)) / 128f))) + ((_e437 * _e438) * (1f + (((0.65f * dot(_e440, _e441)) * sqrt(_e444)) / 128f))));
            let _e452 = p[3u];
            let _e454 = q[3u];
            let _e458 = direct;
            source = ((1f - (0.12f * max(_e452, _e454))) + (1.1f * _e458));
            let _e461 = transmission;
            let _e462 = nextT;
            let _e464 = source;
            let _e466 = scatter;
            scatter = (_e466 + ((_e461 - _e462) * _e464));
            let _e468 = (*lamp);
            let _e470 = pos;
            toLamp = (_e468.xyz - _e470);
            let _e472 = toLamp;
            let _e473 = toLamp;
            d2_ = dot(_e472, _e473);
            let _e476 = (*lamp)[3u];
            let _e477 = (_e476 > 0f);
            phi_655_ = _e477;
            if _e477 {
                let _e478 = d2_;
                let _e480 = (*lamp)[3u];
                let _e482 = (*lamp)[3u];
                phi_655_ = (_e478 < (_e480 * _e482));
            }
            let _e486 = phi_655_;
            if _e486 {
                let _e487 = pos;
                let _e488 = gridLo;
                let _e490 = gridScale;
                uv_1 = clamp((((_e487 - _e488) * _e490) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e494 = uv_1;
                cell = min(floor(_e494), vec3<f32>(6f, 6f, 1f));
                let _e497 = uv_1;
                let _e498 = cell;
                w = (_e497 - _e498);
                let _e501 = cell[0u];
                x = i32(_e501);
                let _e503 = x;
                if (_e503 < 4i) {
                    let _e505 = x;
                    let _e508 = (*maskA)[(_e505 & 3i)];
                    local = _e508;
                } else {
                    let _e509 = x;
                    let _e512 = (*maskB)[(_e509 & 3i)];
                    local = _e512;
                }
                let _e513 = local;
                a0_ = _e513;
                let _e514 = x;
                if (_e514 < 3i) {
                    let _e516 = x;
                    let _e520 = (*maskA)[((_e516 + 1i) & 3i)];
                    local_1 = _e520;
                } else {
                    let _e521 = x;
                    let _e525 = (*maskB)[((_e521 + 1i) & 3i)];
                    local_1 = _e525;
                }
                let _e526 = local_1;
                a1_ = _e526;
                let _e527 = a0_;
                let _e528 = a1_;
                let _e529 = a0_;
                let _e530 = a1_;
                let _e533 = cell[1u];
                let _e536 = cell[2u];
                packedBits = ((vec4<f32>(_e527, _e528, _e529, _e530) * exp2((-(_e533) - (8f * _e536)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e542 = packedBits;
                bits = floor(_e542);
                let _e544 = bits;
                shifted = floor((_e544 * 0.5f));
                let _e547 = bits;
                let _e548 = shifted;
                let _e551 = shifted;
                let _e552 = shifted;
                let _e558 = w[1u];
                vis = mix((_e547 - (_e548 * 2f)), (_e551 - (floor((_e552 * 0.5f)) * 2f)), vec4(_e558));
                let _e561 = vis;
                let _e563 = vis;
                let _e566 = w[0u];
                slices = mix(_e561.xz, _e563.yw, vec2(_e566));
                let _e570 = slices[0u];
                let _e572 = slices[1u];
                let _e574 = w[2u];
                visibility = mix(_e570, _e572, _e574);
                let _e576 = d2_;
                let _e578 = (*lamp)[3u];
                let _e580 = (*lamp)[3u];
                radial = (1f - (_e576 / (_e578 * _e580)));
                let _e584 = direction;
                let _e585 = toLamp;
                let _e587 = d2_;
                mu = (dot(_e584, _e585) / sqrt((_e587 + 64f)));
                let _e591 = mu;
                denom = (1.2025f - (0.9f * _e591));
                let _e594 = denom;
                let _e595 = denom;
                phase = (0.7975f / (_e594 * sqrt(_e595)));
                let _e599 = transmission;
                let _e600 = nextT;
                let _e602 = visibility;
                let _e604 = radial;
                let _e606 = radial;
                let _e608 = phase;
                let _e610 = shaft;
                shaft = (_e610 + (((((_e599 - _e600) * _e602) * _e604) * _e606) * _e608));
            }
            let _e612 = nextT;
            transmission = _e612;
            continue;
        } else {
            break;
        }
        continuing {
            let _e613 = i;
            i = (_e613 + 1i);
        }
    }
    let _e615 = transmission;
    let _e616 = scatter;
    let _e617 = shaft;
    return vec3<f32>(_e615, _e616, _e617);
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
    var phi_1144_: bool;
    var phi_1219_: bool;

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
    param_17 = 2u;
    let _e275 = frag_tex_coord2_1;
    param_18 = _e275;
    param_19 = 2i;
    let _e276 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor2_ = _e276;
    let _e277 = sampledColor0_;
    let _e278 = frag_color0_;
    color0_ = (_e277 * _e278);
    if override_type_3_ {
        let _e280 = sampledColor1_;
        color1_ = _e280;
        let _e281 = sampledColor2_;
        color2_ = _e281;
        let _e282 = color0_;
        let _e284 = color1_;
        let _e287 = color2_;
        let _e289 = ((_e282.xyz + _e284.xyz) + _e287.xyz);
        let _e291 = color0_[3u];
        let _e293 = color1_[3u];
        let _e296 = color2_[3u];
        base = vec4<f32>(_e289.x, _e289.y, _e289.z, ((_e291 * _e293) * _e296));
    } else {
        if override_type_3_1 {
            let _e302 = sampledColor1_;
            let _e303 = frag_color0_;
            color1_1 = (_e302 * _e303);
            let _e305 = sampledColor2_;
            let _e306 = frag_color0_;
            color2_1 = (_e305 * _e306);
            let _e308 = color0_;
            let _e310 = color1_1;
            let _e313 = color2_1;
            let _e315 = ((_e308.xyz + _e310.xyz) + _e313.xyz);
            let _e317 = color0_[3u];
            let _e319 = color1_1[3u];
            let _e322 = color2_1[3u];
            base = vec4<f32>(_e315.x, _e315.y, _e315.z, ((_e317 * _e319) * _e322));
        } else {
            let _e328 = sampledColor1_;
            color1_2 = _e328;
            let _e329 = sampledColor2_;
            color2_2 = _e329;
            let _e330 = color0_;
            let _e332 = color1_2;
            let _e335 = color2_2;
            let _e337 = ((_e330.xyz * _e332.xyz) * _e335.xyz);
            base[0u] = _e337.x;
            base[1u] = _e337.y;
            base[2u] = _e337.z;
            let _e345 = color0_[3u];
            let _e347 = color1_2[3u];
            let _e350 = color2_2[3u];
            base[3u] = ((_e345 * _e347) * _e350);
        }
    }
    phi_1144_ = override_type_3_2;
    if override_type_3_2 {
        let _e354 = unnamed.worldLightParams;
        phi_1144_ = any((_e354.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e359 = phi_1144_;
    if _e359 {
        let _e362 = unnamed.worldLightParams[1u];
        wetness = clamp(_e362, 0f, 1f);
        let _e366 = unnamed.worldLightParams[2u];
        frost = clamp(_e366, 0f, 1f);
        let _e368 = base;
        luminance = dot(_e368.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e371 = wetness;
        let _e373 = base;
        let _e375 = (_e373.xyz * mix(1f, 0.82f, _e371));
        base[0u] = _e375.x;
        base[1u] = _e375.y;
        base[2u] = _e375.z;
        let _e382 = base;
        let _e384 = luminance;
        let _e386 = luminance;
        let _e388 = luminance;
        let _e390 = frost;
        let _e393 = mix(_e382.xyz, vec3<f32>((_e384 * 0.88f), (_e386 * 0.94f), _e388), vec3((_e390 * 0.55f)));
        base[0u] = _e393.x;
        base[1u] = _e393.y;
        base[2u] = _e393.z;
    }
    let _e402 = unnamed.materialFactors[0u];
    if (_e402 >= 0f) {
        let _e405 = unnamed.materialBaseColor;
        let _e406 = base;
        base = (_e406 * _e405);
    }
    let _e411 = unnamed.packed_indices[2i][3u];
    let _e413 = ((_e411 != 0u) && override_type_3_3);
    phi_1219_ = _e413;
    if _e413 {
        let _e414 = textureDimensions(gtaoMap, 0i);
        phi_1219_ = (vec2<i32>(_e414).x > 8i);
    }
    let _e419 = phi_1219_;
    if _e419 {
        let _e420 = sampledColor0_;
        tint_1 = _e420.xyz;
        if override_type_3_4 {
            let _e422 = sampledColor1_;
            tint_1 = _e422.xyz;
        }
        let _e424 = sampledColor0_;
        baked_1 = _e424.xyz;
        if override_type_3_5 {
            let _e426 = sampledColor1_;
            baked_1 = _e426.xyz;
        }
        if override_type_3_6 {
            let _e428 = sampledColor2_;
            baked_1 = _e428.xyz;
        }
        let _e430 = gl_FragCoord_1;
        let _e433 = textureLoad(gtaoMap, vec2<i32>(_e430.xy), 0i);
        let _e434 = tint_1;
        param_20 = _e434;
        let _e435 = baked_1;
        param_21 = _e435;
        param_22 = _e433.xy;
        let _e438 = gl_FragCoord_1[3u];
        param_23 = _e438;
        let _e439 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_20), (&param_21), (&param_22), (&param_23));
        let _e440 = base;
        let _e442 = (_e440.xyz * _e439);
        base[0u] = _e442.x;
        base[1u] = _e442.y;
        base[2u] = _e442.z;
    }
    let _e449 = color0_;
    let _e452 = unnamed.emissionRadiance;
    let _e455 = base;
    let _e457 = (_e455.xyz + (_e449.xyz * _e452.xyz));
    base[0u] = _e457.x;
    base[1u] = _e457.y;
    base[2u] = _e457.z;
    let _e464 = wired_advanced_fog_enabled_u0028_();
    if _e464 {
        let _e465 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e465;
        if override_type_3_7 {
            let _e466 = fogAmount;
            let _e468 = base;
            let _e470 = (_e468.xyz * (1f - _e466));
            base[0u] = _e470.x;
            base[1u] = _e470.y;
            base[2u] = _e470.z;
        } else {
            if override_type_3_8 {
                let _e477 = fogAmount;
                let _e479 = base;
                base = (_e479 * (1f - _e477));
            } else {
                if override_type_3_9 {
                    let _e481 = fogAmount;
                    let _e484 = base[3u];
                    base[3u] = (_e484 * (1f - _e481));
                } else {
                    let _e487 = base;
                    let _e490 = unnamed.advancedFogColorDensity;
                    let _e492 = fogAmount;
                    let _e494 = mix(_e487.xyz, _e490.xyz, vec3(_e492));
                    base[0u] = _e494.x;
                    base[1u] = _e494.y;
                    base[2u] = _e494.z;
                }
            }
        }
    } else {
        if override_type_3_10 {
            let _e501 = base;
            let _e504 = fog[3u];
            let _e506 = (_e501.xyz * (1f - _e504));
            base[0u] = _e506.x;
            base[1u] = _e506.y;
            base[2u] = _e506.z;
        } else {
            if override_type_3_11 {
                let _e513 = base;
                let _e515 = fog[3u];
                base = (_e513 * (1f - _e515));
            } else {
                if override_type_3_12 {
                    let _e519 = base[3u];
                    let _e521 = fog[3u];
                    base[3u] = (_e519 * (1f - _e521));
                } else {
                    let _e525 = base;
                    let _e526 = fog;
                    let _e528 = fog[3u];
                    base = mix(_e525, _e526, vec4(_e528));
                }
            }
        }
    }
    if override_type_3_13 {
        let _e532 = base[3u];
        if (_e532 == 0f) {
            discard;
        }
    } else {
        if override_type_3_14 {
            let _e534 = base;
            let _e536 = base;
            if (dot(_e534.xyz, _e536.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e540 = base;
    out_color = _e540;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e13 = out_color;
    return _e13;
}
