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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e133 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e133 + 0.5f));
    let _e138 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e140 = fogType;
    let _e143 = fogType;
    return (((_e138 > 0.5f) && (_e140 >= 1i)) && (_e143 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e133 = wired_advanced_fog_enabled_u0028_();
    if !(_e133) {
        return 0f;
    }
    let _e136 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e136, 0.000001f));
    let _e141 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e141 + 0.5f));
    let _e144 = fogType_1;
    if (_e144 == 1i) {
        let _e148 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e148 <= 0f) {
            return 0f;
        }
        let _e150 = viewDepth;
        let _e153 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e150 / _e153), 0f, 1f);
    }
    let _e158 = unnamed.advancedFogColorDensity[3u];
    let _e160 = viewDepth;
    opticalDepth = (max(_e158, 0f) * _e160);
    let _e162 = fogType_1;
    if (_e162 == 2i) {
        let _e164 = opticalDepth;
        return clamp((1f - exp(-(_e164))), 0f, 1f);
    }
    let _e169 = opticalDepth;
    let _e170 = opticalDepth;
    return clamp((1f - exp(-((_e169 * _e170)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e133 = (*rgb);
    let _e136 = unnamed.worldLightParams[0u];
    boosted = (_e133 * _e136);
    let _e139 = boosted[0u];
    let _e141 = boosted[1u];
    let _e143 = boosted[2u];
    peak = max(_e139, max(_e141, _e143));
    let _e146 = peak;
    if (_e146 > 1f) {
        let _e148 = peak;
        let _e149 = boosted;
        boosted = (_e149 / vec3(_e148));
    }
    let _e152 = boosted;
    return _e152;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e134 = (*c);
    (*c) = max(_e134, vec3<f32>(0f, 0f, 0f));
    let _e136 = (*c);
    cutoff = (_e136 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e138 = (*c);
    lo = (_e138 / vec3(12.92f));
    let _e141 = (*c);
    hi = pow(((_e141 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e146 = hi;
    let _e147 = lo;
    let _e148 = cutoff;
    return mix(_e146, _e147, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e148));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e136 = (*role);
    let _e138 = (*role);
    let _e143 = unnamed.packed_indices[(_e136 / 4u)][(_e138 % 4u)];
    let _e146 = (*role);
    let _e148 = (*role);
    let _e153 = unnamed.packed_indices[(_e146 / 4u)][(_e148 % 4u)];
    let _e158 = (*uv);
    let _e159 = textureSample(wired_bindless_images[(_e143 & 4095u)], wired_bindless_samplers[((_e153 >> bitcast<u32>(12i)) & 255u)], _e158);
    c_1 = _e159;
    let _e160 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e160))) == 0i) {
        let _e165 = c_1;
        param = _e165.xyz;
        let _e167 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e167.x;
        c_1[1u] = _e167.y;
        c_1[2u] = _e167.z;
    }
    let _e174 = (*slot);
    if (lightmap_slot == (_e174 + 1i)) {
        let _e177 = c_1;
        param_1 = _e177.xyz;
        let _e179 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e179.x;
        c_1[1u] = _e179.y;
        c_1[2u] = _e179.z;
    }
    let _e186 = c_1;
    return _e186;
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
    var phi_648_: bool;

    let _e198 = (*lower);
    lo_1 = _e198.xyz;
    let _e200 = (*upper);
    hi_1 = _e200.xyz;
    let _e202 = (*ray);
    let _e205 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e202)) / max(abs(_e205), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e209 = lo_1;
    let _e210 = (*eye);
    let _e212 = inv;
    a = ((_e209 - _e210) * _e212);
    let _e214 = hi_1;
    let _e215 = (*eye);
    let _e217 = inv;
    b = ((_e214 - _e215) * _e217);
    let _e219 = a;
    let _e220 = b;
    nearT = min(_e219, _e220);
    let _e222 = a;
    let _e223 = b;
    farT = max(_e222, _e223);
    let _e226 = nearT[0u];
    let _e228 = nearT[1u];
    let _e230 = nearT[2u];
    enter = max(0f, max(_e226, max(_e228, _e230)));
    let _e235 = farT[0u];
    let _e237 = farT[1u];
    let _e239 = farT[2u];
    leave = min(1f, min(_e235, min(_e237, _e239)));
    let _e243 = leave;
    let _e244 = enter;
    if (_e243 <= _e244) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e247 = (*lower)[3u];
    let _e249 = scale;
    p = floor((vec4(_e247) / _e249));
    let _e253 = (*upper)[3u];
    let _e255 = scale;
    q = floor((vec4(_e253) / _e255));
    let _e258 = p;
    let _e259 = p;
    p = ((_e258 - (floor((_e259 / vec4(64f))) * 64f)) / vec4(63f));
    let _e267 = q;
    let _e268 = q;
    q = ((_e267 - (floor((_e268 / vec4(64f))) * 64f)) / vec4(63f));
    let _e276 = hi_1;
    let _e277 = lo_1;
    extent = ((_e276 - _e277) + vec3<f32>(0f, 0f, 128f));
    let _e280 = lo_1;
    let _e281 = p;
    let _e283 = extent;
    lightA = (_e280 + (_e281.xyz * _e283));
    let _e286 = lo_1;
    let _e287 = q;
    let _e289 = extent;
    lightB = (_e286 + (_e287.xyz * _e289));
    let _e293 = hi_1[2u];
    let _e295 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e293 - _e295) * 0.4f)));
    let _e300 = (*ray);
    distanceToSurface = max(length(_e300), 0.0001f);
    let _e303 = (*ray);
    let _e304 = distanceToSurface;
    direction = (_e303 / vec3(_e304));
    let _e307 = leave;
    let _e308 = enter;
    strideT = ((_e307 - _e308) * 0.25f);
    let _e311 = distanceToSurface;
    let _e312 = strideT;
    let _e314 = (*extinction);
    stepStops = ((_e311 * _e312) * _e314);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e316 = lo_1;
    let _e317 = (*lamp);
    let _e320 = (*lamp)[3u];
    gridLo = max(_e316, (_e317.xyz - vec3(_e320)));
    let _e324 = hi_1;
    let _e325 = (*lamp);
    let _e328 = (*lamp)[3u];
    gridHi = min(_e324, (_e325.xyz + vec3(_e328)));
    let _e332 = gridHi;
    let _e333 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e332 - _e333), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e337 = i;
        if (_e337 < 4i) {
            let _e339 = (*eye);
            let _e340 = (*ray);
            let _e341 = enter;
            let _e342 = i;
            let _e345 = strideT;
            pos = (_e339 + (_e340 * (_e341 + ((f32(_e342) + 0.5f) * _e345))));
            let _e351 = hi_1[2u];
            let _e353 = pos[2u];
            height = max((_e351 - _e353), 0f);
            let _e356 = pos;
            fold = sin(dot(_e356, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e359 = fold;
            let _e360 = pos;
            let _e362 = fold;
            strata = (_e359 * sin((dot(_e360, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e362)));
            let _e366 = height;
            let _e367 = strata;
            layer = max(0f, (_e366 * (1f + (0.32f * _e367))));
            let _e372 = edge;
            let _e373 = layer;
            let _e375 = height;
            let _e381 = strata;
            density = ((smoothstep(0f, _e372, _e373) * (0.78f + (0.42f * min((_e375 / 64f), 1f)))) * (1f + (0.22f * _e381)));
            let _e385 = transmission;
            let _e386 = stepStops;
            let _e388 = density;
            nextT = (_e385 * exp2((-(_e386) * _e388)));
            let _e392 = lightA;
            let _e393 = pos;
            da = (_e392 - _e393);
            let _e395 = lightB;
            let _e396 = pos;
            db = (_e395 - _e396);
            let _e398 = da;
            let _e399 = da;
            fallA = (16384f / (16384f + dot(_e398, _e399)));
            let _e403 = db;
            let _e404 = db;
            fallB = (16384f / (16384f + dot(_e403, _e404)));
            let _e409 = p[3u];
            let _e410 = fallA;
            let _e412 = direction;
            let _e413 = da;
            let _e416 = fallA;
            let _e423 = q[3u];
            let _e424 = fallB;
            let _e426 = direction;
            let _e427 = db;
            let _e430 = fallB;
            direct = (((_e409 * _e410) * (1f + (((0.65f * dot(_e412, _e413)) * sqrt(_e416)) / 128f))) + ((_e423 * _e424) * (1f + (((0.65f * dot(_e426, _e427)) * sqrt(_e430)) / 128f))));
            let _e438 = p[3u];
            let _e440 = q[3u];
            let _e444 = direct;
            source = ((1f - (0.12f * max(_e438, _e440))) + (1.1f * _e444));
            let _e447 = transmission;
            let _e448 = nextT;
            let _e450 = source;
            let _e452 = scatter;
            scatter = (_e452 + ((_e447 - _e448) * _e450));
            let _e454 = (*lamp);
            let _e456 = pos;
            toLamp = (_e454.xyz - _e456);
            let _e458 = toLamp;
            let _e459 = toLamp;
            d2_ = dot(_e458, _e459);
            let _e462 = (*lamp)[3u];
            let _e463 = (_e462 > 0f);
            phi_648_ = _e463;
            if _e463 {
                let _e464 = d2_;
                let _e466 = (*lamp)[3u];
                let _e468 = (*lamp)[3u];
                phi_648_ = (_e464 < (_e466 * _e468));
            }
            let _e472 = phi_648_;
            if _e472 {
                let _e473 = pos;
                let _e474 = gridLo;
                let _e476 = gridScale;
                uv_1 = clamp((((_e473 - _e474) * _e476) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e480 = uv_1;
                cell = min(floor(_e480), vec3<f32>(6f, 6f, 1f));
                let _e483 = uv_1;
                let _e484 = cell;
                w = (_e483 - _e484);
                let _e487 = cell[0u];
                x = i32(_e487);
                let _e489 = x;
                if (_e489 < 4i) {
                    let _e491 = x;
                    let _e494 = (*maskA)[(_e491 & 3i)];
                    local = _e494;
                } else {
                    let _e495 = x;
                    let _e498 = (*maskB)[(_e495 & 3i)];
                    local = _e498;
                }
                let _e499 = local;
                a0_ = _e499;
                let _e500 = x;
                if (_e500 < 3i) {
                    let _e502 = x;
                    let _e506 = (*maskA)[((_e502 + 1i) & 3i)];
                    local_1 = _e506;
                } else {
                    let _e507 = x;
                    let _e511 = (*maskB)[((_e507 + 1i) & 3i)];
                    local_1 = _e511;
                }
                let _e512 = local_1;
                a1_ = _e512;
                let _e513 = a0_;
                let _e514 = a1_;
                let _e515 = a0_;
                let _e516 = a1_;
                let _e519 = cell[1u];
                let _e522 = cell[2u];
                packedBits = ((vec4<f32>(_e513, _e514, _e515, _e516) * exp2((-(_e519) - (8f * _e522)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e528 = packedBits;
                bits = floor(_e528);
                let _e530 = bits;
                shifted = floor((_e530 * 0.5f));
                let _e533 = bits;
                let _e534 = shifted;
                let _e537 = shifted;
                let _e538 = shifted;
                let _e544 = w[1u];
                vis = mix((_e533 - (_e534 * 2f)), (_e537 - (floor((_e538 * 0.5f)) * 2f)), vec4(_e544));
                let _e547 = vis;
                let _e549 = vis;
                let _e552 = w[0u];
                slices = mix(_e547.xz, _e549.yw, vec2(_e552));
                let _e556 = slices[0u];
                let _e558 = slices[1u];
                let _e560 = w[2u];
                visibility = mix(_e556, _e558, _e560);
                let _e562 = d2_;
                let _e564 = (*lamp)[3u];
                let _e566 = (*lamp)[3u];
                radial = (1f - (_e562 / (_e564 * _e566)));
                let _e570 = direction;
                let _e571 = toLamp;
                let _e573 = d2_;
                mu = (dot(_e570, _e571) / sqrt((_e573 + 64f)));
                let _e577 = mu;
                denom = (1.2025f - (0.9f * _e577));
                let _e580 = denom;
                let _e581 = denom;
                phase = (0.7975f / (_e580 * sqrt(_e581)));
                let _e585 = transmission;
                let _e586 = nextT;
                let _e588 = visibility;
                let _e590 = radial;
                let _e592 = radial;
                let _e594 = phase;
                let _e596 = shaft;
                shaft = (_e596 + (((((_e585 - _e586) * _e588) * _e590) * _e592) * _e594));
            }
            let _e598 = nextT;
            transmission = _e598;
            continue;
        } else {
            break;
        }
        continuing {
            let _e599 = i;
            i = (_e599 + 1i);
        }
    }
    let _e601 = transmission;
    let _e602 = scatter;
    let _e603 = shaft;
    return vec3<f32>(_e601, _e602, _e603);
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
    var fogAmount: f32;
    var phi_1118_: bool;

    let _e168 = unnamed.fogEyeT[3u];
    if (_e168 > 0f) {
        let _e170 = fog_tex_coord_1;
        let _e172 = unnamed.fogEyeT;
        let _e176 = unnamed.fogEyeT;
        param_2 = _e176.xyz;
        param_3 = (_e170 - _e172.xyz);
        let _e179 = unnamed.fogDistanceVector;
        param_4 = _e179;
        let _e181 = unnamed.fogDepthVector;
        param_5 = _e181;
        let _e184 = unnamed.fogEyeT[3u];
        param_6 = _e184;
        let _e186 = unnamed.fogLamp;
        param_7 = _e186;
        let _e188 = unnamed.fogMaskA;
        param_8 = _e188;
        let _e190 = unnamed.fogMaskB;
        param_9 = _e190;
        let _e191 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e191;
        let _e193 = transfer[0u];
        opacity = (1f - _e193);
        let _e196 = unnamed.fogColor;
        let _e199 = transfer[1u];
        let _e202 = unnamed.fogRgb;
        let _e205 = transfer[2u];
        let _e208 = opacity;
        let _e211 = (((_e196.xyz * _e199) + (_e202.xyz * _e205)) / vec3(max(_e208, 0.000001f)));
        let _e212 = opacity;
        let _e215 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e211.x, _e211.y, _e211.z, (_e212 * _e215));
    } else {
        let _e224 = unnamed.packed_indices[0i][3u];
        let _e230 = unnamed.packed_indices[0i][3u];
        let _e235 = fog_tex_coord_1;
        let _e237 = textureSample(wired_bindless_images[(_e224 & 4095u)], wired_bindless_samplers[((_e230 >> bitcast<u32>(12i)) & 255u)], _e235.xy);
        let _e239 = unnamed.fogColor;
        fog = (_e237 * _e239);
    }
    let _e241 = frag_color0In_1;
    param_10 = _e241.xyz;
    let _e243 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e245 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e243.x, _e243.y, _e243.z, _e245);
    let _e250 = frag_color1In_1;
    param_11 = _e250.xyz;
    let _e252 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e254 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e252.x, _e252.y, _e252.z, _e254);
    param_12 = 0u;
    let _e259 = frag_tex_coord0_1;
    param_13 = _e259;
    param_14 = 0i;
    let _e260 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e260;
    param_15 = 1u;
    let _e261 = frag_tex_coord1_1;
    param_16 = _e261;
    param_17 = 1i;
    let _e262 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor1_ = _e262;
    let _e263 = sampledColor0_;
    let _e264 = frag_color0_;
    color0_ = (_e263 * _e264);
    if override_type_3_2 {
        let _e266 = sampledColor1_;
        let _e267 = frag_color1_;
        color1_ = (_e266 * _e267);
        let _e269 = color0_;
        let _e271 = color1_;
        let _e273 = (_e269.xyz + _e271.xyz);
        let _e275 = color0_[3u];
        let _e277 = color1_[3u];
        base = vec4<f32>(_e273.x, _e273.y, _e273.z, (_e275 * _e277));
    } else {
        if override_type_3_3 {
            let _e283 = sampledColor1_;
            let _e284 = frag_color1_;
            color1_1 = (_e283 * _e284);
            let _e287 = color0_[3u];
            let _e288 = color0_;
            color0_ = (_e288 * _e287);
            let _e291 = color1_1[3u];
            let _e292 = color1_1;
            color1_1 = (_e292 * _e291);
            let _e294 = color0_;
            let _e296 = color1_1;
            let _e298 = (_e294.xyz + _e296.xyz);
            let _e300 = color0_[3u];
            let _e302 = color1_1[3u];
            base = vec4<f32>(_e298.x, _e298.y, _e298.z, (_e300 * _e302));
        } else {
            if override_type_3_4 {
                let _e308 = sampledColor1_;
                let _e309 = frag_color1_;
                color1_2 = (_e308 * _e309);
                let _e312 = color0_[3u];
                let _e314 = color0_;
                color0_ = (_e314 * (1f - _e312));
                let _e317 = color1_2[3u];
                let _e319 = color1_2;
                color1_2 = (_e319 * (1f - _e317));
                let _e321 = color0_;
                let _e323 = color1_2;
                let _e325 = (_e321.xyz + _e323.xyz);
                let _e327 = color0_[3u];
                let _e329 = color1_2[3u];
                base = vec4<f32>(_e325.x, _e325.y, _e325.z, (_e327 * _e329));
            } else {
                if override_type_3_5 {
                    let _e335 = sampledColor1_;
                    let _e336 = frag_color1_;
                    color1_3 = (_e335 * _e336);
                    let _e338 = color0_;
                    let _e339 = color1_3;
                    let _e341 = color1_3[3u];
                    base = mix(_e338, _e339, vec4(_e341));
                } else {
                    if override_type_3_6 {
                        let _e344 = sampledColor1_;
                        let _e345 = frag_color1_;
                        color1_4 = (_e344 * _e345);
                        let _e347 = color1_4;
                        let _e348 = color0_;
                        let _e350 = color1_4[3u];
                        base = mix(_e347, _e348, vec4(_e350));
                    } else {
                        if override_type_3_7 {
                            let _e353 = sampledColor1_;
                            let _e354 = frag_color1_;
                            color1_5 = (_e353 * _e354);
                            let _e356 = color1_5;
                            let _e358 = color1_5[3u];
                            let _e361 = color0_;
                            base = ((_e356 + vec4(_e358)) * _e361);
                        } else {
                            let _e363 = sampledColor1_;
                            let _e364 = frag_color1_;
                            color1_6 = (_e363 * _e364);
                            let _e366 = color0_;
                            let _e368 = color1_6;
                            let _e370 = (_e366.xyz * _e368.xyz);
                            base[0u] = _e370.x;
                            base[1u] = _e370.y;
                            base[2u] = _e370.z;
                            let _e378 = color0_[3u];
                            let _e380 = color1_6[3u];
                            base[3u] = (_e378 * _e380);
                        }
                    }
                }
            }
        }
    }
    phi_1118_ = override_type_3_8;
    if override_type_3_8 {
        let _e384 = unnamed.worldLightParams;
        phi_1118_ = any((_e384.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e389 = phi_1118_;
    if _e389 {
        let _e392 = unnamed.worldLightParams[1u];
        wetness = clamp(_e392, 0f, 1f);
        let _e396 = unnamed.worldLightParams[2u];
        frost = clamp(_e396, 0f, 1f);
        let _e398 = base;
        luminance = dot(_e398.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e401 = wetness;
        let _e403 = base;
        let _e405 = (_e403.xyz * mix(1f, 0.82f, _e401));
        base[0u] = _e405.x;
        base[1u] = _e405.y;
        base[2u] = _e405.z;
        let _e412 = base;
        let _e414 = luminance;
        let _e416 = luminance;
        let _e418 = luminance;
        let _e420 = frost;
        let _e423 = mix(_e412.xyz, vec3<f32>((_e414 * 0.88f), (_e416 * 0.94f), _e418), vec3((_e420 * 0.55f)));
        base[0u] = _e423.x;
        base[1u] = _e423.y;
        base[2u] = _e423.z;
    }
    let _e432 = unnamed.materialFactors[0u];
    if (_e432 >= 0f) {
        let _e435 = unnamed.materialBaseColor;
        let _e436 = base;
        base = (_e436 * _e435);
    }
    let _e438 = color0_;
    let _e441 = unnamed.emissionRadiance;
    let _e444 = base;
    let _e446 = (_e444.xyz + (_e438.xyz * _e441.xyz));
    base[0u] = _e446.x;
    base[1u] = _e446.y;
    base[2u] = _e446.z;
    let _e453 = wired_advanced_fog_enabled_u0028_();
    if _e453 {
        let _e454 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e454;
        if override_type_3_9 {
            let _e455 = fogAmount;
            let _e457 = base;
            let _e459 = (_e457.xyz * (1f - _e455));
            base[0u] = _e459.x;
            base[1u] = _e459.y;
            base[2u] = _e459.z;
        } else {
            if override_type_3_10 {
                let _e466 = fogAmount;
                let _e468 = base;
                base = (_e468 * (1f - _e466));
            } else {
                if override_type_3_11 {
                    let _e470 = fogAmount;
                    let _e473 = base[3u];
                    base[3u] = (_e473 * (1f - _e470));
                } else {
                    let _e476 = base;
                    let _e479 = unnamed.advancedFogColorDensity;
                    let _e481 = fogAmount;
                    let _e483 = mix(_e476.xyz, _e479.xyz, vec3(_e481));
                    base[0u] = _e483.x;
                    base[1u] = _e483.y;
                    base[2u] = _e483.z;
                }
            }
        }
    } else {
        if override_type_3_12 {
            let _e490 = base;
            let _e493 = fog[3u];
            let _e495 = (_e490.xyz * (1f - _e493));
            base[0u] = _e495.x;
            base[1u] = _e495.y;
            base[2u] = _e495.z;
        } else {
            if override_type_3_13 {
                let _e502 = base;
                let _e504 = fog[3u];
                base = (_e502 * (1f - _e504));
            } else {
                if override_type_3_14 {
                    let _e508 = base[3u];
                    let _e510 = fog[3u];
                    base[3u] = (_e508 * (1f - _e510));
                } else {
                    let _e514 = base;
                    let _e515 = fog;
                    let _e517 = fog[3u];
                    base = mix(_e514, _e515, vec4(_e517));
                }
            }
        }
    }
    if override_type_3_15 {
        let _e521 = base[3u];
        if (_e521 == 0f) {
            discard;
        }
    } else {
        if override_type_3_16 {
            let _e523 = base;
            let _e525 = base;
            if (dot(_e523.xyz, _e525.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e529 = base;
    out_color = _e529;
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
