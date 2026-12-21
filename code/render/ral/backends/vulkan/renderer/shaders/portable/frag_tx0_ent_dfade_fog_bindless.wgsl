enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    ent_color0_: vec4<f32>,
    ent_color1_: vec4<f32>,
    ent_color2_: vec4<f32>,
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
@id(0) override alpha_test_func: i32 = 0i;
override override_type_3_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_3_1: bool = (alpha_test_func == 2i);
override override_type_3_2: bool = (alpha_test_func == 3i);
override override_type_3_3: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_4: bool = (acff == 1i);
override override_type_3_5: bool = (acff == 2i);
override override_type_3_6: bool = (acff == 3i);
override override_type_3_7: bool = (acff == 1i);
override override_type_3_8: bool = (acff == 2i);
override override_type_3_9: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_10: bool = (discard_mode == 1i);
override override_type_3_11: bool = (discard_mode == 2i);
@id(11) override depth_fade_scale: f32 = 2f;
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e128 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e128 + 0.5f));
    let _e133 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e135 = fogType;
    let _e138 = fogType;
    return (((_e133 > 0.5f) && (_e135 >= 1i)) && (_e138 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e128 = wired_advanced_fog_enabled_u0028_();
    if !(_e128) {
        return 0f;
    }
    let _e131 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e131, 0.000001f));
    let _e136 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e136 + 0.5f));
    let _e139 = fogType_1;
    if (_e139 == 1i) {
        let _e143 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e143 <= 0f) {
            return 0f;
        }
        let _e145 = viewDepth;
        let _e148 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e145 / _e148), 0f, 1f);
    }
    let _e153 = unnamed.advancedFogColorDensity[3u];
    let _e155 = viewDepth;
    opticalDepth = (max(_e153, 0f) * _e155);
    let _e157 = fogType_1;
    if (_e157 == 2i) {
        let _e159 = opticalDepth;
        return clamp((1f - exp(-(_e159))), 0f, 1f);
    }
    let _e164 = opticalDepth;
    let _e165 = opticalDepth;
    return clamp((1f - exp(-((_e164 * _e165)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e128 = (*rgb);
    let _e131 = unnamed.worldLightParams[0u];
    boosted = (_e128 * _e131);
    let _e134 = boosted[0u];
    let _e136 = boosted[1u];
    let _e138 = boosted[2u];
    peak = max(_e134, max(_e136, _e138));
    let _e141 = peak;
    if (_e141 > 1f) {
        let _e143 = peak;
        let _e144 = boosted;
        boosted = (_e144 / vec3(_e143));
    }
    let _e147 = boosted;
    return _e147;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e129 = (*c);
    (*c) = max(_e129, vec3<f32>(0f, 0f, 0f));
    let _e131 = (*c);
    cutoff = (_e131 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e133 = (*c);
    lo = (_e133 / vec3(12.92f));
    let _e136 = (*c);
    hi = pow(((_e136 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e141 = hi;
    let _e142 = lo;
    let _e143 = cutoff;
    return mix(_e141, _e142, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e143));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e131 = (*role);
    let _e133 = (*role);
    let _e138 = unnamed.packed_indices[(_e131 / 4u)][(_e133 % 4u)];
    let _e141 = (*role);
    let _e143 = (*role);
    let _e148 = unnamed.packed_indices[(_e141 / 4u)][(_e143 % 4u)];
    let _e153 = (*uv);
    let _e154 = textureSample(wired_bindless_images[(_e138 & 4095u)], wired_bindless_samplers[((_e148 >> bitcast<u32>(12i)) & 255u)], _e153);
    c_1 = _e154;
    let _e155 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e155))) == 0i) {
        let _e160 = c_1;
        param = _e160.xyz;
        let _e162 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e162.x;
        c_1[1u] = _e162.y;
        c_1[2u] = _e162.z;
    }
    let _e169 = (*slot);
    if (lightmap_slot == (_e169 + 1i)) {
        let _e172 = c_1;
        param_1 = _e172.xyz;
        let _e174 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e174.x;
        c_1[1u] = _e174.y;
        c_1[2u] = _e174.z;
    }
    let _e181 = c_1;
    return _e181;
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

    let _e193 = (*lower);
    lo_1 = _e193.xyz;
    let _e195 = (*upper);
    hi_1 = _e195.xyz;
    let _e197 = (*ray);
    let _e200 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e197)) / max(abs(_e200), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e204 = lo_1;
    let _e205 = (*eye);
    let _e207 = inv;
    a = ((_e204 - _e205) * _e207);
    let _e209 = hi_1;
    let _e210 = (*eye);
    let _e212 = inv;
    b = ((_e209 - _e210) * _e212);
    let _e214 = a;
    let _e215 = b;
    nearT = min(_e214, _e215);
    let _e217 = a;
    let _e218 = b;
    farT = max(_e217, _e218);
    let _e221 = nearT[0u];
    let _e223 = nearT[1u];
    let _e225 = nearT[2u];
    enter = max(0f, max(_e221, max(_e223, _e225)));
    let _e230 = farT[0u];
    let _e232 = farT[1u];
    let _e234 = farT[2u];
    leave = min(1f, min(_e230, min(_e232, _e234)));
    let _e238 = leave;
    let _e239 = enter;
    if (_e238 <= _e239) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e242 = (*lower)[3u];
    let _e244 = scale;
    p = floor((vec4(_e242) / _e244));
    let _e248 = (*upper)[3u];
    let _e250 = scale;
    q = floor((vec4(_e248) / _e250));
    let _e253 = p;
    let _e254 = p;
    p = ((_e253 - (floor((_e254 / vec4(64f))) * 64f)) / vec4(63f));
    let _e262 = q;
    let _e263 = q;
    q = ((_e262 - (floor((_e263 / vec4(64f))) * 64f)) / vec4(63f));
    let _e271 = hi_1;
    let _e272 = lo_1;
    extent = ((_e271 - _e272) + vec3<f32>(0f, 0f, 128f));
    let _e275 = lo_1;
    let _e276 = p;
    let _e278 = extent;
    lightA = (_e275 + (_e276.xyz * _e278));
    let _e281 = lo_1;
    let _e282 = q;
    let _e284 = extent;
    lightB = (_e281 + (_e282.xyz * _e284));
    let _e288 = hi_1[2u];
    let _e290 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e288 - _e290) * 0.4f)));
    let _e295 = (*ray);
    distanceToSurface = max(length(_e295), 0.0001f);
    let _e298 = (*ray);
    let _e299 = distanceToSurface;
    direction = (_e298 / vec3(_e299));
    let _e302 = leave;
    let _e303 = enter;
    strideT = ((_e302 - _e303) * 0.25f);
    let _e306 = distanceToSurface;
    let _e307 = strideT;
    let _e309 = (*extinction);
    stepStops = ((_e306 * _e307) * _e309);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e311 = lo_1;
    let _e312 = (*lamp);
    let _e315 = (*lamp)[3u];
    gridLo = max(_e311, (_e312.xyz - vec3(_e315)));
    let _e319 = hi_1;
    let _e320 = (*lamp);
    let _e323 = (*lamp)[3u];
    gridHi = min(_e319, (_e320.xyz + vec3(_e323)));
    let _e327 = gridHi;
    let _e328 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e327 - _e328), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e332 = i;
        if (_e332 < 4i) {
            let _e334 = (*eye);
            let _e335 = (*ray);
            let _e336 = enter;
            let _e337 = i;
            let _e340 = strideT;
            pos = (_e334 + (_e335 * (_e336 + ((f32(_e337) + 0.5f) * _e340))));
            let _e346 = hi_1[2u];
            let _e348 = pos[2u];
            height = max((_e346 - _e348), 0f);
            let _e351 = pos;
            fold = sin(dot(_e351, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e354 = fold;
            let _e355 = pos;
            let _e357 = fold;
            strata = (_e354 * sin((dot(_e355, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e357)));
            let _e361 = height;
            let _e362 = strata;
            layer = max(0f, (_e361 * (1f + (0.32f * _e362))));
            let _e367 = edge;
            let _e368 = layer;
            let _e370 = height;
            let _e376 = strata;
            density = ((smoothstep(0f, _e367, _e368) * (0.78f + (0.42f * min((_e370 / 64f), 1f)))) * (1f + (0.22f * _e376)));
            let _e380 = transmission;
            let _e381 = stepStops;
            let _e383 = density;
            nextT = (_e380 * exp2((-(_e381) * _e383)));
            let _e387 = lightA;
            let _e388 = pos;
            da = (_e387 - _e388);
            let _e390 = lightB;
            let _e391 = pos;
            db = (_e390 - _e391);
            let _e393 = da;
            let _e394 = da;
            fallA = (16384f / (16384f + dot(_e393, _e394)));
            let _e398 = db;
            let _e399 = db;
            fallB = (16384f / (16384f + dot(_e398, _e399)));
            let _e404 = p[3u];
            let _e405 = fallA;
            let _e407 = direction;
            let _e408 = da;
            let _e411 = fallA;
            let _e418 = q[3u];
            let _e419 = fallB;
            let _e421 = direction;
            let _e422 = db;
            let _e425 = fallB;
            direct = (((_e404 * _e405) * (1f + (((0.65f * dot(_e407, _e408)) * sqrt(_e411)) / 128f))) + ((_e418 * _e419) * (1f + (((0.65f * dot(_e421, _e422)) * sqrt(_e425)) / 128f))));
            let _e433 = p[3u];
            let _e435 = q[3u];
            let _e439 = direct;
            source = ((1f - (0.12f * max(_e433, _e435))) + (1.1f * _e439));
            let _e442 = transmission;
            let _e443 = nextT;
            let _e445 = source;
            let _e447 = scatter;
            scatter = (_e447 + ((_e442 - _e443) * _e445));
            let _e449 = (*lamp);
            let _e451 = pos;
            toLamp = (_e449.xyz - _e451);
            let _e453 = toLamp;
            let _e454 = toLamp;
            d2_ = dot(_e453, _e454);
            let _e457 = (*lamp)[3u];
            let _e458 = (_e457 > 0f);
            phi_648_ = _e458;
            if _e458 {
                let _e459 = d2_;
                let _e461 = (*lamp)[3u];
                let _e463 = (*lamp)[3u];
                phi_648_ = (_e459 < (_e461 * _e463));
            }
            let _e467 = phi_648_;
            if _e467 {
                let _e468 = pos;
                let _e469 = gridLo;
                let _e471 = gridScale;
                uv_1 = clamp((((_e468 - _e469) * _e471) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e475 = uv_1;
                cell = min(floor(_e475), vec3<f32>(6f, 6f, 1f));
                let _e478 = uv_1;
                let _e479 = cell;
                w = (_e478 - _e479);
                let _e482 = cell[0u];
                x = i32(_e482);
                let _e484 = x;
                if (_e484 < 4i) {
                    let _e486 = x;
                    let _e489 = (*maskA)[(_e486 & 3i)];
                    local = _e489;
                } else {
                    let _e490 = x;
                    let _e493 = (*maskB)[(_e490 & 3i)];
                    local = _e493;
                }
                let _e494 = local;
                a0_ = _e494;
                let _e495 = x;
                if (_e495 < 3i) {
                    let _e497 = x;
                    let _e501 = (*maskA)[((_e497 + 1i) & 3i)];
                    local_1 = _e501;
                } else {
                    let _e502 = x;
                    let _e506 = (*maskB)[((_e502 + 1i) & 3i)];
                    local_1 = _e506;
                }
                let _e507 = local_1;
                a1_ = _e507;
                let _e508 = a0_;
                let _e509 = a1_;
                let _e510 = a0_;
                let _e511 = a1_;
                let _e514 = cell[1u];
                let _e517 = cell[2u];
                packedBits = ((vec4<f32>(_e508, _e509, _e510, _e511) * exp2((-(_e514) - (8f * _e517)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e523 = packedBits;
                bits = floor(_e523);
                let _e525 = bits;
                shifted = floor((_e525 * 0.5f));
                let _e528 = bits;
                let _e529 = shifted;
                let _e532 = shifted;
                let _e533 = shifted;
                let _e539 = w[1u];
                vis = mix((_e528 - (_e529 * 2f)), (_e532 - (floor((_e533 * 0.5f)) * 2f)), vec4(_e539));
                let _e542 = vis;
                let _e544 = vis;
                let _e547 = w[0u];
                slices = mix(_e542.xz, _e544.yw, vec2(_e547));
                let _e551 = slices[0u];
                let _e553 = slices[1u];
                let _e555 = w[2u];
                visibility = mix(_e551, _e553, _e555);
                let _e557 = d2_;
                let _e559 = (*lamp)[3u];
                let _e561 = (*lamp)[3u];
                radial = (1f - (_e557 / (_e559 * _e561)));
                let _e565 = direction;
                let _e566 = toLamp;
                let _e568 = d2_;
                mu = (dot(_e565, _e566) / sqrt((_e568 + 64f)));
                let _e572 = mu;
                denom = (1.2025f - (0.9f * _e572));
                let _e575 = denom;
                let _e576 = denom;
                phase = (0.7975f / (_e575 * sqrt(_e576)));
                let _e580 = transmission;
                let _e581 = nextT;
                let _e583 = visibility;
                let _e585 = radial;
                let _e587 = radial;
                let _e589 = phase;
                let _e591 = shaft;
                shaft = (_e591 + (((((_e580 - _e581) * _e583) * _e585) * _e587) * _e589));
            }
            let _e593 = nextT;
            transmission = _e593;
            continue;
        } else {
            break;
        }
        continuing {
            let _e594 = i;
            i = (_e594 + 1i);
        }
    }
    let _e596 = transmission;
    let _e597 = scatter;
    let _e598 = shaft;
    return vec3<f32>(_e596, _e597, _e598);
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
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var screenUV: vec2<f32>;
    var sceneDepth: f32;
    var fragDepth: f32;
    var depthDiff: f32;
    var fadeFactor: f32;
    var phi_970_: bool;

    let _e153 = unnamed.fogEyeT[3u];
    if (_e153 > 0f) {
        let _e155 = fog_tex_coord_1;
        let _e157 = unnamed.fogEyeT;
        let _e161 = unnamed.fogEyeT;
        param_2 = _e161.xyz;
        param_3 = (_e155 - _e157.xyz);
        let _e164 = unnamed.fogDistanceVector;
        param_4 = _e164;
        let _e166 = unnamed.fogDepthVector;
        param_5 = _e166;
        let _e169 = unnamed.fogEyeT[3u];
        param_6 = _e169;
        let _e171 = unnamed.fogLamp;
        param_7 = _e171;
        let _e173 = unnamed.fogMaskA;
        param_8 = _e173;
        let _e175 = unnamed.fogMaskB;
        param_9 = _e175;
        let _e176 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e176;
        let _e178 = transfer[0u];
        opacity = (1f - _e178);
        let _e181 = unnamed.fogColor;
        let _e184 = transfer[1u];
        let _e187 = unnamed.fogRgb;
        let _e190 = transfer[2u];
        let _e193 = opacity;
        let _e196 = (((_e181.xyz * _e184) + (_e187.xyz * _e190)) / vec3(max(_e193, 0.000001f)));
        let _e197 = opacity;
        let _e200 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e196.x, _e196.y, _e196.z, (_e197 * _e200));
    } else {
        let _e209 = unnamed.packed_indices[0i][3u];
        let _e215 = unnamed.packed_indices[0i][3u];
        let _e220 = fog_tex_coord_1;
        let _e222 = textureSample(wired_bindless_images[(_e209 & 4095u)], wired_bindless_samplers[((_e215 >> bitcast<u32>(12i)) & 255u)], _e220.xy);
        let _e224 = unnamed.fogColor;
        fog = (_e222 * _e224);
    }
    param_10 = 0u;
    let _e226 = frag_tex_coord0_1;
    param_11 = _e226;
    param_12 = 0i;
    let _e227 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e227;
    let _e228 = sampledColor0_;
    let _e230 = unnamed.ent_color0_;
    color0_ = (_e228 * _e230);
    let _e232 = color0_;
    base = _e232;
    if override_type_3_ {
        let _e234 = color0_[3u];
        if (_e234 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e237 = color0_[3u];
            if (_e237 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e240 = color0_[3u];
                if (_e240 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e242 = color0_;
    base = _e242;
    phi_970_ = override_type_3_3;
    if override_type_3_3 {
        let _e244 = unnamed.worldLightParams;
        phi_970_ = any((_e244.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e249 = phi_970_;
    if _e249 {
        let _e252 = unnamed.worldLightParams[1u];
        wetness = clamp(_e252, 0f, 1f);
        let _e256 = unnamed.worldLightParams[2u];
        frost = clamp(_e256, 0f, 1f);
        let _e258 = base;
        luminance = dot(_e258.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e261 = wetness;
        let _e263 = base;
        let _e265 = (_e263.xyz * mix(1f, 0.82f, _e261));
        base[0u] = _e265.x;
        base[1u] = _e265.y;
        base[2u] = _e265.z;
        let _e272 = base;
        let _e274 = luminance;
        let _e276 = luminance;
        let _e278 = luminance;
        let _e280 = frost;
        let _e283 = mix(_e272.xyz, vec3<f32>((_e274 * 0.88f), (_e276 * 0.94f), _e278), vec3((_e280 * 0.55f)));
        base[0u] = _e283.x;
        base[1u] = _e283.y;
        base[2u] = _e283.z;
    }
    let _e292 = unnamed.materialFactors[0u];
    if (_e292 >= 0f) {
        let _e295 = unnamed.materialBaseColor;
        let _e296 = base;
        base = (_e296 * _e295);
    }
    let _e298 = color0_;
    let _e301 = unnamed.emissionRadiance;
    let _e304 = base;
    let _e306 = (_e304.xyz + (_e298.xyz * _e301.xyz));
    base[0u] = _e306.x;
    base[1u] = _e306.y;
    base[2u] = _e306.z;
    let _e313 = wired_advanced_fog_enabled_u0028_();
    if _e313 {
        let _e314 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e314;
        if override_type_3_4 {
            let _e315 = fogAmount;
            let _e317 = base;
            let _e319 = (_e317.xyz * (1f - _e315));
            base[0u] = _e319.x;
            base[1u] = _e319.y;
            base[2u] = _e319.z;
        } else {
            if override_type_3_5 {
                let _e326 = fogAmount;
                let _e328 = base;
                base = (_e328 * (1f - _e326));
            } else {
                if override_type_3_6 {
                    let _e330 = fogAmount;
                    let _e333 = base[3u];
                    base[3u] = (_e333 * (1f - _e330));
                } else {
                    let _e336 = base;
                    let _e339 = unnamed.advancedFogColorDensity;
                    let _e341 = fogAmount;
                    let _e343 = mix(_e336.xyz, _e339.xyz, vec3(_e341));
                    base[0u] = _e343.x;
                    base[1u] = _e343.y;
                    base[2u] = _e343.z;
                }
            }
        }
    } else {
        if override_type_3_7 {
            let _e350 = base;
            let _e353 = fog[3u];
            let _e355 = (_e350.xyz * (1f - _e353));
            base[0u] = _e355.x;
            base[1u] = _e355.y;
            base[2u] = _e355.z;
        } else {
            if override_type_3_8 {
                let _e362 = base;
                let _e364 = fog[3u];
                base = (_e362 * (1f - _e364));
            } else {
                if override_type_3_9 {
                    let _e368 = base[3u];
                    let _e370 = fog[3u];
                    base[3u] = (_e368 * (1f - _e370));
                } else {
                    let _e374 = base;
                    let _e375 = fog;
                    let _e377 = fog[3u];
                    base = mix(_e374, _e375, vec4(_e377));
                }
            }
        }
    }
    if override_type_3_10 {
        let _e381 = base[3u];
        if (_e381 == 0f) {
            discard;
        }
    } else {
        if override_type_3_11 {
            let _e383 = base;
            let _e385 = base;
            if (dot(_e383.xyz, _e385.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e389 = gl_FragCoord_1;
    let _e394 = unnamed.packed_indices[1i][0u];
    let _e400 = unnamed.packed_indices[1i][0u];
    let _e405 = textureDimensions(wired_bindless_images[(_e394 & 4095u)], 0i);
    screenUV = (_e389.xy / vec2<f32>(vec2<i32>(_e405)));
    let _e412 = unnamed.packed_indices[1i][0u];
    let _e418 = unnamed.packed_indices[1i][0u];
    let _e423 = screenUV;
    let _e424 = textureSample(wired_bindless_images[(_e412 & 4095u)], wired_bindless_samplers[((_e418 >> bitcast<u32>(12i)) & 255u)], _e423);
    sceneDepth = _e424.x;
    let _e427 = gl_FragCoord_1[2u];
    fragDepth = _e427;
    let _e428 = fragDepth;
    let _e429 = sceneDepth;
    depthDiff = (_e428 - _e429);
    let _e432 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e432);
    let _e434 = fadeFactor;
    let _e436 = base[3u];
    base[3u] = (_e436 * _e434);
    let _e439 = fadeFactor;
    let _e440 = base;
    let _e442 = (_e440.xyz * _e439);
    base[0u] = _e442.x;
    base[1u] = _e442.y;
    base[2u] = _e442.z;
    let _e449 = base;
    out_color = _e449;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e7 = out_color;
    return _e7;
}
