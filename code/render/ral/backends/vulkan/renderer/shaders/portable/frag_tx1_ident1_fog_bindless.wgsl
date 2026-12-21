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
@id(10) override acff: i32 = 0i;
override override_type_3_3: bool = (acff == 1i);
override override_type_3_4: bool = (acff == 2i);
override override_type_3_5: bool = (acff == 3i);
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_9: bool = (discard_mode == 1i);
override override_type_3_10: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e125 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e125 + 0.5f));
    let _e130 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e132 = fogType;
    let _e135 = fogType;
    return (((_e130 > 0.5f) && (_e132 >= 1i)) && (_e135 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e125 = wired_advanced_fog_enabled_u0028_();
    if !(_e125) {
        return 0f;
    }
    let _e128 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e128, 0.000001f));
    let _e133 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e133 + 0.5f));
    let _e136 = fogType_1;
    if (_e136 == 1i) {
        let _e140 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e140 <= 0f) {
            return 0f;
        }
        let _e142 = viewDepth;
        let _e145 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e142 / _e145), 0f, 1f);
    }
    let _e150 = unnamed.advancedFogColorDensity[3u];
    let _e152 = viewDepth;
    opticalDepth = (max(_e150, 0f) * _e152);
    let _e154 = fogType_1;
    if (_e154 == 2i) {
        let _e156 = opticalDepth;
        return clamp((1f - exp(-(_e156))), 0f, 1f);
    }
    let _e161 = opticalDepth;
    let _e162 = opticalDepth;
    return clamp((1f - exp(-((_e161 * _e162)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e125 = (*rgb);
    let _e128 = unnamed.worldLightParams[0u];
    boosted = (_e125 * _e128);
    let _e131 = boosted[0u];
    let _e133 = boosted[1u];
    let _e135 = boosted[2u];
    peak = max(_e131, max(_e133, _e135));
    let _e138 = peak;
    if (_e138 > 1f) {
        let _e140 = peak;
        let _e141 = boosted;
        boosted = (_e141 / vec3(_e140));
    }
    let _e144 = boosted;
    return _e144;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e126 = (*c);
    (*c) = max(_e126, vec3<f32>(0f, 0f, 0f));
    let _e128 = (*c);
    cutoff = (_e128 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e130 = (*c);
    lo = (_e130 / vec3(12.92f));
    let _e133 = (*c);
    hi = pow(((_e133 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e138 = hi;
    let _e139 = lo;
    let _e140 = cutoff;
    return mix(_e138, _e139, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e140));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e128 = (*role);
    let _e130 = (*role);
    let _e135 = unnamed.packed_indices[(_e128 / 4u)][(_e130 % 4u)];
    let _e138 = (*role);
    let _e140 = (*role);
    let _e145 = unnamed.packed_indices[(_e138 / 4u)][(_e140 % 4u)];
    let _e150 = (*uv);
    let _e151 = textureSample(wired_bindless_images[(_e135 & 4095u)], wired_bindless_samplers[((_e145 >> bitcast<u32>(12i)) & 255u)], _e150);
    c_1 = _e151;
    let _e152 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e152))) == 0i) {
        let _e157 = c_1;
        param = _e157.xyz;
        let _e159 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e159.x;
        c_1[1u] = _e159.y;
        c_1[2u] = _e159.z;
    }
    let _e166 = (*slot);
    if (lightmap_slot == (_e166 + 1i)) {
        let _e169 = c_1;
        param_1 = _e169.xyz;
        let _e171 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e171.x;
        c_1[1u] = _e171.y;
        c_1[2u] = _e171.z;
    }
    let _e178 = c_1;
    return _e178;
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

    let _e190 = (*lower);
    lo_1 = _e190.xyz;
    let _e192 = (*upper);
    hi_1 = _e192.xyz;
    let _e194 = (*ray);
    let _e197 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e194)) / max(abs(_e197), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e201 = lo_1;
    let _e202 = (*eye);
    let _e204 = inv;
    a = ((_e201 - _e202) * _e204);
    let _e206 = hi_1;
    let _e207 = (*eye);
    let _e209 = inv;
    b = ((_e206 - _e207) * _e209);
    let _e211 = a;
    let _e212 = b;
    nearT = min(_e211, _e212);
    let _e214 = a;
    let _e215 = b;
    farT = max(_e214, _e215);
    let _e218 = nearT[0u];
    let _e220 = nearT[1u];
    let _e222 = nearT[2u];
    enter = max(0f, max(_e218, max(_e220, _e222)));
    let _e227 = farT[0u];
    let _e229 = farT[1u];
    let _e231 = farT[2u];
    leave = min(1f, min(_e227, min(_e229, _e231)));
    let _e235 = leave;
    let _e236 = enter;
    if (_e235 <= _e236) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e239 = (*lower)[3u];
    let _e241 = scale;
    p = floor((vec4(_e239) / _e241));
    let _e245 = (*upper)[3u];
    let _e247 = scale;
    q = floor((vec4(_e245) / _e247));
    let _e250 = p;
    let _e251 = p;
    p = ((_e250 - (floor((_e251 / vec4(64f))) * 64f)) / vec4(63f));
    let _e259 = q;
    let _e260 = q;
    q = ((_e259 - (floor((_e260 / vec4(64f))) * 64f)) / vec4(63f));
    let _e268 = hi_1;
    let _e269 = lo_1;
    extent = ((_e268 - _e269) + vec3<f32>(0f, 0f, 128f));
    let _e272 = lo_1;
    let _e273 = p;
    let _e275 = extent;
    lightA = (_e272 + (_e273.xyz * _e275));
    let _e278 = lo_1;
    let _e279 = q;
    let _e281 = extent;
    lightB = (_e278 + (_e279.xyz * _e281));
    let _e285 = hi_1[2u];
    let _e287 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e285 - _e287) * 0.4f)));
    let _e292 = (*ray);
    distanceToSurface = max(length(_e292), 0.0001f);
    let _e295 = (*ray);
    let _e296 = distanceToSurface;
    direction = (_e295 / vec3(_e296));
    let _e299 = leave;
    let _e300 = enter;
    strideT = ((_e299 - _e300) * 0.25f);
    let _e303 = distanceToSurface;
    let _e304 = strideT;
    let _e306 = (*extinction);
    stepStops = ((_e303 * _e304) * _e306);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e308 = lo_1;
    let _e309 = (*lamp);
    let _e312 = (*lamp)[3u];
    gridLo = max(_e308, (_e309.xyz - vec3(_e312)));
    let _e316 = hi_1;
    let _e317 = (*lamp);
    let _e320 = (*lamp)[3u];
    gridHi = min(_e316, (_e317.xyz + vec3(_e320)));
    let _e324 = gridHi;
    let _e325 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e324 - _e325), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e329 = i;
        if (_e329 < 4i) {
            let _e331 = (*eye);
            let _e332 = (*ray);
            let _e333 = enter;
            let _e334 = i;
            let _e337 = strideT;
            pos = (_e331 + (_e332 * (_e333 + ((f32(_e334) + 0.5f) * _e337))));
            let _e343 = hi_1[2u];
            let _e345 = pos[2u];
            height = max((_e343 - _e345), 0f);
            let _e348 = pos;
            fold = sin(dot(_e348, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e351 = fold;
            let _e352 = pos;
            let _e354 = fold;
            strata = (_e351 * sin((dot(_e352, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e354)));
            let _e358 = height;
            let _e359 = strata;
            layer = max(0f, (_e358 * (1f + (0.32f * _e359))));
            let _e364 = edge;
            let _e365 = layer;
            let _e367 = height;
            let _e373 = strata;
            density = ((smoothstep(0f, _e364, _e365) * (0.78f + (0.42f * min((_e367 / 64f), 1f)))) * (1f + (0.22f * _e373)));
            let _e377 = transmission;
            let _e378 = stepStops;
            let _e380 = density;
            nextT = (_e377 * exp2((-(_e378) * _e380)));
            let _e384 = lightA;
            let _e385 = pos;
            da = (_e384 - _e385);
            let _e387 = lightB;
            let _e388 = pos;
            db = (_e387 - _e388);
            let _e390 = da;
            let _e391 = da;
            fallA = (16384f / (16384f + dot(_e390, _e391)));
            let _e395 = db;
            let _e396 = db;
            fallB = (16384f / (16384f + dot(_e395, _e396)));
            let _e401 = p[3u];
            let _e402 = fallA;
            let _e404 = direction;
            let _e405 = da;
            let _e408 = fallA;
            let _e415 = q[3u];
            let _e416 = fallB;
            let _e418 = direction;
            let _e419 = db;
            let _e422 = fallB;
            direct = (((_e401 * _e402) * (1f + (((0.65f * dot(_e404, _e405)) * sqrt(_e408)) / 128f))) + ((_e415 * _e416) * (1f + (((0.65f * dot(_e418, _e419)) * sqrt(_e422)) / 128f))));
            let _e430 = p[3u];
            let _e432 = q[3u];
            let _e436 = direct;
            source = ((1f - (0.12f * max(_e430, _e432))) + (1.1f * _e436));
            let _e439 = transmission;
            let _e440 = nextT;
            let _e442 = source;
            let _e444 = scatter;
            scatter = (_e444 + ((_e439 - _e440) * _e442));
            let _e446 = (*lamp);
            let _e448 = pos;
            toLamp = (_e446.xyz - _e448);
            let _e450 = toLamp;
            let _e451 = toLamp;
            d2_ = dot(_e450, _e451);
            let _e454 = (*lamp)[3u];
            let _e455 = (_e454 > 0f);
            phi_648_ = _e455;
            if _e455 {
                let _e456 = d2_;
                let _e458 = (*lamp)[3u];
                let _e460 = (*lamp)[3u];
                phi_648_ = (_e456 < (_e458 * _e460));
            }
            let _e464 = phi_648_;
            if _e464 {
                let _e465 = pos;
                let _e466 = gridLo;
                let _e468 = gridScale;
                uv_1 = clamp((((_e465 - _e466) * _e468) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e472 = uv_1;
                cell = min(floor(_e472), vec3<f32>(6f, 6f, 1f));
                let _e475 = uv_1;
                let _e476 = cell;
                w = (_e475 - _e476);
                let _e479 = cell[0u];
                x = i32(_e479);
                let _e481 = x;
                if (_e481 < 4i) {
                    let _e483 = x;
                    let _e486 = (*maskA)[(_e483 & 3i)];
                    local = _e486;
                } else {
                    let _e487 = x;
                    let _e490 = (*maskB)[(_e487 & 3i)];
                    local = _e490;
                }
                let _e491 = local;
                a0_ = _e491;
                let _e492 = x;
                if (_e492 < 3i) {
                    let _e494 = x;
                    let _e498 = (*maskA)[((_e494 + 1i) & 3i)];
                    local_1 = _e498;
                } else {
                    let _e499 = x;
                    let _e503 = (*maskB)[((_e499 + 1i) & 3i)];
                    local_1 = _e503;
                }
                let _e504 = local_1;
                a1_ = _e504;
                let _e505 = a0_;
                let _e506 = a1_;
                let _e507 = a0_;
                let _e508 = a1_;
                let _e511 = cell[1u];
                let _e514 = cell[2u];
                packedBits = ((vec4<f32>(_e505, _e506, _e507, _e508) * exp2((-(_e511) - (8f * _e514)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e520 = packedBits;
                bits = floor(_e520);
                let _e522 = bits;
                shifted = floor((_e522 * 0.5f));
                let _e525 = bits;
                let _e526 = shifted;
                let _e529 = shifted;
                let _e530 = shifted;
                let _e536 = w[1u];
                vis = mix((_e525 - (_e526 * 2f)), (_e529 - (floor((_e530 * 0.5f)) * 2f)), vec4(_e536));
                let _e539 = vis;
                let _e541 = vis;
                let _e544 = w[0u];
                slices = mix(_e539.xz, _e541.yw, vec2(_e544));
                let _e548 = slices[0u];
                let _e550 = slices[1u];
                let _e552 = w[2u];
                visibility = mix(_e548, _e550, _e552);
                let _e554 = d2_;
                let _e556 = (*lamp)[3u];
                let _e558 = (*lamp)[3u];
                radial = (1f - (_e554 / (_e556 * _e558)));
                let _e562 = direction;
                let _e563 = toLamp;
                let _e565 = d2_;
                mu = (dot(_e562, _e563) / sqrt((_e565 + 64f)));
                let _e569 = mu;
                denom = (1.2025f - (0.9f * _e569));
                let _e572 = denom;
                let _e573 = denom;
                phase = (0.7975f / (_e572 * sqrt(_e573)));
                let _e577 = transmission;
                let _e578 = nextT;
                let _e580 = visibility;
                let _e582 = radial;
                let _e584 = radial;
                let _e586 = phase;
                let _e588 = shaft;
                shaft = (_e588 + (((((_e577 - _e578) * _e580) * _e582) * _e584) * _e586));
            }
            let _e590 = nextT;
            transmission = _e590;
            continue;
        } else {
            break;
        }
        continuing {
            let _e591 = i;
            i = (_e591 + 1i);
        }
    }
    let _e593 = transmission;
    let _e594 = scatter;
    let _e595 = shaft;
    return vec3<f32>(_e593, _e594, _e595);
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
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1001_: bool;

    let _e152 = unnamed.fogEyeT[3u];
    if (_e152 > 0f) {
        let _e154 = fog_tex_coord_1;
        let _e156 = unnamed.fogEyeT;
        let _e160 = unnamed.fogEyeT;
        param_2 = _e160.xyz;
        param_3 = (_e154 - _e156.xyz);
        let _e163 = unnamed.fogDistanceVector;
        param_4 = _e163;
        let _e165 = unnamed.fogDepthVector;
        param_5 = _e165;
        let _e168 = unnamed.fogEyeT[3u];
        param_6 = _e168;
        let _e170 = unnamed.fogLamp;
        param_7 = _e170;
        let _e172 = unnamed.fogMaskA;
        param_8 = _e172;
        let _e174 = unnamed.fogMaskB;
        param_9 = _e174;
        let _e175 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e175;
        let _e177 = transfer[0u];
        opacity = (1f - _e177);
        let _e180 = unnamed.fogColor;
        let _e183 = transfer[1u];
        let _e186 = unnamed.fogRgb;
        let _e189 = transfer[2u];
        let _e192 = opacity;
        let _e195 = (((_e180.xyz * _e183) + (_e186.xyz * _e189)) / vec3(max(_e192, 0.000001f)));
        let _e196 = opacity;
        let _e199 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e195.x, _e195.y, _e195.z, (_e196 * _e199));
    } else {
        let _e208 = unnamed.packed_indices[0i][3u];
        let _e214 = unnamed.packed_indices[0i][3u];
        let _e219 = fog_tex_coord_1;
        let _e221 = textureSample(wired_bindless_images[(_e208 & 4095u)], wired_bindless_samplers[((_e214 >> bitcast<u32>(12i)) & 255u)], _e219.xy);
        let _e223 = unnamed.fogColor;
        fog = (_e221 * _e223);
    }
    param_10 = 0u;
    let _e225 = frag_tex_coord0_1;
    param_11 = _e225;
    param_12 = 0i;
    let _e226 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e226;
    param_13 = 1u;
    let _e227 = frag_tex_coord1_1;
    param_14 = _e227;
    param_15 = 1i;
    let _e228 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e228;
    let _e229 = sampledColor0_;
    color0_ = _e229;
    if override_type_3_ {
        let _e230 = sampledColor1_;
        color1_ = _e230;
        let _e231 = color0_;
        let _e233 = color1_;
        let _e235 = (_e231.xyz + _e233.xyz);
        let _e237 = color0_[3u];
        let _e239 = color1_[3u];
        base = vec4<f32>(_e235.x, _e235.y, _e235.z, (_e237 * _e239));
    } else {
        if override_type_3_1 {
            let _e245 = sampledColor1_;
            color1_1 = _e245;
            let _e246 = color0_;
            let _e248 = color1_1;
            let _e250 = (_e246.xyz + _e248.xyz);
            let _e252 = color0_[3u];
            let _e254 = color1_1[3u];
            base = vec4<f32>(_e250.x, _e250.y, _e250.z, (_e252 * _e254));
        } else {
            let _e260 = sampledColor1_;
            color1_2 = _e260;
            let _e261 = color0_;
            let _e263 = color1_2;
            let _e265 = (_e261.xyz * _e263.xyz);
            base[0u] = _e265.x;
            base[1u] = _e265.y;
            base[2u] = _e265.z;
            let _e273 = color0_[3u];
            let _e275 = color1_2[3u];
            base[3u] = (_e273 * _e275);
        }
    }
    phi_1001_ = override_type_3_2;
    if override_type_3_2 {
        let _e279 = unnamed.worldLightParams;
        phi_1001_ = any((_e279.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e284 = phi_1001_;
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
    let _e333 = color0_;
    let _e336 = unnamed.emissionRadiance;
    let _e339 = base;
    let _e341 = (_e339.xyz + (_e333.xyz * _e336.xyz));
    base[0u] = _e341.x;
    base[1u] = _e341.y;
    base[2u] = _e341.z;
    let _e348 = wired_advanced_fog_enabled_u0028_();
    if _e348 {
        let _e349 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e349;
        if override_type_3_3 {
            let _e350 = fogAmount;
            let _e352 = base;
            let _e354 = (_e352.xyz * (1f - _e350));
            base[0u] = _e354.x;
            base[1u] = _e354.y;
            base[2u] = _e354.z;
        } else {
            if override_type_3_4 {
                let _e361 = fogAmount;
                let _e363 = base;
                base = (_e363 * (1f - _e361));
            } else {
                if override_type_3_5 {
                    let _e365 = fogAmount;
                    let _e368 = base[3u];
                    base[3u] = (_e368 * (1f - _e365));
                } else {
                    let _e371 = base;
                    let _e374 = unnamed.advancedFogColorDensity;
                    let _e376 = fogAmount;
                    let _e378 = mix(_e371.xyz, _e374.xyz, vec3(_e376));
                    base[0u] = _e378.x;
                    base[1u] = _e378.y;
                    base[2u] = _e378.z;
                }
            }
        }
    } else {
        if override_type_3_6 {
            let _e385 = base;
            let _e388 = fog[3u];
            let _e390 = (_e385.xyz * (1f - _e388));
            base[0u] = _e390.x;
            base[1u] = _e390.y;
            base[2u] = _e390.z;
        } else {
            if override_type_3_7 {
                let _e397 = base;
                let _e399 = fog[3u];
                base = (_e397 * (1f - _e399));
            } else {
                if override_type_3_8 {
                    let _e403 = base[3u];
                    let _e405 = fog[3u];
                    base[3u] = (_e403 * (1f - _e405));
                } else {
                    let _e409 = base;
                    let _e410 = fog;
                    let _e412 = fog[3u];
                    base = mix(_e409, _e410, vec4(_e412));
                }
            }
        }
    }
    if override_type_3_9 {
        let _e416 = base[3u];
        if (_e416 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e418 = base;
            let _e420 = base;
            if (dot(_e418.xyz, _e420.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e424 = base;
    out_color = _e424;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e9 = out_color;
    return _e9;
}
