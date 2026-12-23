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
var<private> frag_color2In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e135 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e135 + 0.5f));
    let _e140 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e142 = fogType;
    let _e145 = fogType;
    return (((_e140 > 0.5f) && (_e142 >= 1i)) && (_e145 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e135 = wired_advanced_fog_enabled_u0028_();
    if !(_e135) {
        return 0f;
    }
    let _e138 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e138, 0.000001f));
    let _e143 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e143 + 0.5f));
    let _e146 = fogType_1;
    if (_e146 == 1i) {
        let _e150 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e150 <= 0f) {
            return 0f;
        }
        let _e152 = viewDepth;
        let _e155 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e152 / _e155), 0f, 1f);
    }
    let _e160 = unnamed.advancedFogColorDensity[3u];
    let _e162 = viewDepth;
    opticalDepth = (max(_e160, 0f) * _e162);
    let _e164 = fogType_1;
    if (_e164 == 2i) {
        let _e166 = opticalDepth;
        return clamp((1f - exp(-(_e166))), 0f, 1f);
    }
    let _e171 = opticalDepth;
    let _e172 = opticalDepth;
    return clamp((1f - exp(-((_e171 * _e172)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e135 = (*rgb);
    let _e138 = unnamed.worldLightParams[0u];
    boosted = (_e135 * _e138);
    let _e141 = boosted[0u];
    let _e143 = boosted[1u];
    let _e145 = boosted[2u];
    peak = max(_e141, max(_e143, _e145));
    let _e148 = peak;
    if (_e148 > 1f) {
        let _e150 = peak;
        let _e151 = boosted;
        boosted = (_e151 / vec3(_e150));
    }
    let _e154 = boosted;
    return _e154;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e136 = (*c);
    (*c) = max(_e136, vec3<f32>(0f, 0f, 0f));
    let _e138 = (*c);
    cutoff = (_e138 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e140 = (*c);
    lo = (_e140 / vec3(12.92f));
    let _e143 = (*c);
    hi = pow(((_e143 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e148 = hi;
    let _e149 = lo;
    let _e150 = cutoff;
    return mix(_e148, _e149, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e150));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e138 = (*role);
    let _e140 = (*role);
    let _e145 = unnamed.packed_indices[(_e138 / 4u)][(_e140 % 4u)];
    let _e148 = (*role);
    let _e150 = (*role);
    let _e155 = unnamed.packed_indices[(_e148 / 4u)][(_e150 % 4u)];
    let _e160 = (*uv);
    let _e161 = textureSample(wired_bindless_images[(_e145 & 4095u)], wired_bindless_samplers[((_e155 >> bitcast<u32>(12i)) & 255u)], _e160);
    c_1 = _e161;
    let _e162 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e162))) == 0i) {
        let _e167 = c_1;
        param = _e167.xyz;
        let _e169 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e169.x;
        c_1[1u] = _e169.y;
        c_1[2u] = _e169.z;
    }
    let _e176 = (*slot);
    if (lightmap_slot == (_e176 + 1i)) {
        let _e179 = c_1;
        param_1 = _e179.xyz;
        let _e181 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e181.x;
        c_1[1u] = _e181.y;
        c_1[2u] = _e181.z;
    }
    let _e188 = c_1;
    return _e188;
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

    let _e200 = (*lower);
    lo_1 = _e200.xyz;
    let _e202 = (*upper);
    hi_1 = _e202.xyz;
    let _e204 = (*ray);
    let _e207 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e204)) / max(abs(_e207), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e211 = lo_1;
    let _e212 = (*eye);
    let _e214 = inv;
    a = ((_e211 - _e212) * _e214);
    let _e216 = hi_1;
    let _e217 = (*eye);
    let _e219 = inv;
    b = ((_e216 - _e217) * _e219);
    let _e221 = a;
    let _e222 = b;
    nearT = min(_e221, _e222);
    let _e224 = a;
    let _e225 = b;
    farT = max(_e224, _e225);
    let _e228 = nearT[0u];
    let _e230 = nearT[1u];
    let _e232 = nearT[2u];
    enter = max(0f, max(_e228, max(_e230, _e232)));
    let _e237 = farT[0u];
    let _e239 = farT[1u];
    let _e241 = farT[2u];
    leave = min(1f, min(_e237, min(_e239, _e241)));
    let _e245 = leave;
    let _e246 = enter;
    if (_e245 <= _e246) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e249 = (*lower)[3u];
    let _e251 = scale;
    p = floor((vec4(_e249) / _e251));
    let _e255 = (*upper)[3u];
    let _e257 = scale;
    q = floor((vec4(_e255) / _e257));
    let _e260 = p;
    let _e261 = p;
    p = ((_e260 - (floor((_e261 / vec4(64f))) * 64f)) / vec4(63f));
    let _e269 = q;
    let _e270 = q;
    q = ((_e269 - (floor((_e270 / vec4(64f))) * 64f)) / vec4(63f));
    let _e278 = hi_1;
    let _e279 = lo_1;
    extent = ((_e278 - _e279) + vec3<f32>(0f, 0f, 128f));
    let _e282 = lo_1;
    let _e283 = p;
    let _e285 = extent;
    lightA = (_e282 + (_e283.xyz * _e285));
    let _e288 = lo_1;
    let _e289 = q;
    let _e291 = extent;
    lightB = (_e288 + (_e289.xyz * _e291));
    let _e295 = hi_1[2u];
    let _e297 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e295 - _e297) * 0.4f)));
    let _e302 = (*ray);
    distanceToSurface = max(length(_e302), 0.0001f);
    let _e305 = (*ray);
    let _e306 = distanceToSurface;
    direction = (_e305 / vec3(_e306));
    let _e309 = leave;
    let _e310 = enter;
    strideT = ((_e309 - _e310) * 0.25f);
    let _e313 = distanceToSurface;
    let _e314 = strideT;
    let _e316 = (*extinction);
    stepStops = ((_e313 * _e314) * _e316);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e318 = lo_1;
    let _e319 = (*lamp);
    let _e322 = (*lamp)[3u];
    gridLo = max(_e318, (_e319.xyz - vec3(_e322)));
    let _e326 = hi_1;
    let _e327 = (*lamp);
    let _e330 = (*lamp)[3u];
    gridHi = min(_e326, (_e327.xyz + vec3(_e330)));
    let _e334 = gridHi;
    let _e335 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e334 - _e335), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e339 = i;
        if (_e339 < 4i) {
            let _e341 = (*eye);
            let _e342 = (*ray);
            let _e343 = enter;
            let _e344 = i;
            let _e347 = strideT;
            pos = (_e341 + (_e342 * (_e343 + ((f32(_e344) + 0.5f) * _e347))));
            let _e353 = hi_1[2u];
            let _e355 = pos[2u];
            height = max((_e353 - _e355), 0f);
            let _e358 = pos;
            fold = sin(dot(_e358, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e361 = fold;
            let _e362 = pos;
            let _e364 = fold;
            strata = (_e361 * sin((dot(_e362, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e364)));
            let _e368 = height;
            let _e369 = strata;
            layer = max(0f, (_e368 * (1f + (0.32f * _e369))));
            let _e374 = edge;
            let _e375 = layer;
            let _e377 = height;
            let _e383 = strata;
            density = ((smoothstep(0f, _e374, _e375) * (0.78f + (0.42f * min((_e377 / 64f), 1f)))) * (1f + (0.22f * _e383)));
            let _e387 = transmission;
            let _e388 = stepStops;
            let _e390 = density;
            nextT = (_e387 * exp2((-(_e388) * _e390)));
            let _e394 = lightA;
            let _e395 = pos;
            da = (_e394 - _e395);
            let _e397 = lightB;
            let _e398 = pos;
            db = (_e397 - _e398);
            let _e400 = da;
            let _e401 = da;
            fallA = (16384f / (16384f + dot(_e400, _e401)));
            let _e405 = db;
            let _e406 = db;
            fallB = (16384f / (16384f + dot(_e405, _e406)));
            let _e411 = p[3u];
            let _e412 = fallA;
            let _e414 = direction;
            let _e415 = da;
            let _e418 = fallA;
            let _e425 = q[3u];
            let _e426 = fallB;
            let _e428 = direction;
            let _e429 = db;
            let _e432 = fallB;
            direct = (((_e411 * _e412) * (1f + (((0.65f * dot(_e414, _e415)) * sqrt(_e418)) / 128f))) + ((_e425 * _e426) * (1f + (((0.65f * dot(_e428, _e429)) * sqrt(_e432)) / 128f))));
            let _e440 = p[3u];
            let _e442 = q[3u];
            let _e446 = direct;
            source = ((1f - (0.12f * max(_e440, _e442))) + (1.1f * _e446));
            let _e449 = transmission;
            let _e450 = nextT;
            let _e452 = source;
            let _e454 = scatter;
            scatter = (_e454 + ((_e449 - _e450) * _e452));
            let _e456 = (*lamp);
            let _e458 = pos;
            toLamp = (_e456.xyz - _e458);
            let _e460 = toLamp;
            let _e461 = toLamp;
            d2_ = dot(_e460, _e461);
            let _e464 = (*lamp)[3u];
            let _e465 = (_e464 > 0f);
            phi_648_ = _e465;
            if _e465 {
                let _e466 = d2_;
                let _e468 = (*lamp)[3u];
                let _e470 = (*lamp)[3u];
                phi_648_ = (_e466 < (_e468 * _e470));
            }
            let _e474 = phi_648_;
            if _e474 {
                let _e475 = pos;
                let _e476 = gridLo;
                let _e478 = gridScale;
                uv_1 = clamp((((_e475 - _e476) * _e478) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e482 = uv_1;
                cell = min(floor(_e482), vec3<f32>(6f, 6f, 1f));
                let _e485 = uv_1;
                let _e486 = cell;
                w = (_e485 - _e486);
                let _e489 = cell[0u];
                x = i32(_e489);
                let _e491 = x;
                if (_e491 < 4i) {
                    let _e493 = x;
                    let _e496 = (*maskA)[(_e493 & 3i)];
                    local = _e496;
                } else {
                    let _e497 = x;
                    let _e500 = (*maskB)[(_e497 & 3i)];
                    local = _e500;
                }
                let _e501 = local;
                a0_ = _e501;
                let _e502 = x;
                if (_e502 < 3i) {
                    let _e504 = x;
                    let _e508 = (*maskA)[((_e504 + 1i) & 3i)];
                    local_1 = _e508;
                } else {
                    let _e509 = x;
                    let _e513 = (*maskB)[((_e509 + 1i) & 3i)];
                    local_1 = _e513;
                }
                let _e514 = local_1;
                a1_ = _e514;
                let _e515 = a0_;
                let _e516 = a1_;
                let _e517 = a0_;
                let _e518 = a1_;
                let _e521 = cell[1u];
                let _e524 = cell[2u];
                packedBits = ((vec4<f32>(_e515, _e516, _e517, _e518) * exp2((-(_e521) - (8f * _e524)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e530 = packedBits;
                bits = floor(_e530);
                let _e532 = bits;
                shifted = floor((_e532 * 0.5f));
                let _e535 = bits;
                let _e536 = shifted;
                let _e539 = shifted;
                let _e540 = shifted;
                let _e546 = w[1u];
                vis = mix((_e535 - (_e536 * 2f)), (_e539 - (floor((_e540 * 0.5f)) * 2f)), vec4(_e546));
                let _e549 = vis;
                let _e551 = vis;
                let _e554 = w[0u];
                slices = mix(_e549.xz, _e551.yw, vec2(_e554));
                let _e558 = slices[0u];
                let _e560 = slices[1u];
                let _e562 = w[2u];
                visibility = mix(_e558, _e560, _e562);
                let _e564 = d2_;
                let _e566 = (*lamp)[3u];
                let _e568 = (*lamp)[3u];
                radial = (1f - (_e564 / (_e566 * _e568)));
                let _e572 = direction;
                let _e573 = toLamp;
                let _e575 = d2_;
                mu = (dot(_e572, _e573) / sqrt((_e575 + 64f)));
                let _e579 = mu;
                denom = (1.2025f - (0.9f * _e579));
                let _e582 = denom;
                let _e583 = denom;
                phase = (0.7975f / (_e582 * sqrt(_e583)));
                let _e587 = transmission;
                let _e588 = nextT;
                let _e590 = visibility;
                let _e592 = radial;
                let _e594 = radial;
                let _e596 = phase;
                let _e598 = shaft;
                shaft = (_e598 + (((((_e587 - _e588) * _e590) * _e592) * _e594) * _e596));
            }
            let _e600 = nextT;
            transmission = _e600;
            continue;
        } else {
            break;
        }
        continuing {
            let _e601 = i;
            i = (_e601 + 1i);
        }
    }
    let _e603 = transmission;
    let _e604 = scatter;
    let _e605 = shaft;
    return vec3<f32>(_e603, _e604, _e605);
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
    var fogAmount: f32;
    var phi_1214_: bool;

    let _e183 = unnamed.fogEyeT[3u];
    if (_e183 > 0f) {
        let _e185 = fog_tex_coord_1;
        let _e187 = unnamed.fogEyeT;
        let _e191 = unnamed.fogEyeT;
        param_2 = _e191.xyz;
        param_3 = (_e185 - _e187.xyz);
        let _e194 = unnamed.fogDistanceVector;
        param_4 = _e194;
        let _e196 = unnamed.fogDepthVector;
        param_5 = _e196;
        let _e199 = unnamed.fogEyeT[3u];
        param_6 = _e199;
        let _e201 = unnamed.fogLamp;
        param_7 = _e201;
        let _e203 = unnamed.fogMaskA;
        param_8 = _e203;
        let _e205 = unnamed.fogMaskB;
        param_9 = _e205;
        let _e206 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e206;
        let _e208 = transfer[0u];
        opacity = (1f - _e208);
        let _e211 = unnamed.fogColor;
        let _e214 = transfer[1u];
        let _e217 = unnamed.fogRgb;
        let _e220 = transfer[2u];
        let _e223 = opacity;
        let _e226 = (((_e211.xyz * _e214) + (_e217.xyz * _e220)) / vec3(max(_e223, 0.000001f)));
        let _e227 = opacity;
        let _e230 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e226.x, _e226.y, _e226.z, (_e227 * _e230));
    } else {
        let _e239 = unnamed.packed_indices[0i][3u];
        let _e245 = unnamed.packed_indices[0i][3u];
        let _e250 = fog_tex_coord_1;
        let _e252 = textureSample(wired_bindless_images[(_e239 & 4095u)], wired_bindless_samplers[((_e245 >> bitcast<u32>(12i)) & 255u)], _e250.xy);
        let _e254 = unnamed.fogColor;
        fog = (_e252 * _e254);
    }
    let _e256 = frag_color0In_1;
    param_10 = _e256.xyz;
    let _e258 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e260 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e258.x, _e258.y, _e258.z, _e260);
    let _e265 = frag_color1In_1;
    param_11 = _e265.xyz;
    let _e267 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e269 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e267.x, _e267.y, _e267.z, _e269);
    let _e274 = frag_color2In_1;
    param_12 = _e274.xyz;
    let _e276 = sRGBToLinear_u0028_vf3_u003b((&param_12));
    let _e278 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e276.x, _e276.y, _e276.z, _e278);
    param_13 = 0u;
    let _e283 = frag_tex_coord0_1;
    param_14 = _e283;
    param_15 = 0i;
    let _e284 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e284;
    param_16 = 1u;
    let _e285 = frag_tex_coord1_1;
    param_17 = _e285;
    param_18 = 1i;
    let _e286 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e286;
    param_19 = 2u;
    let _e287 = frag_tex_coord2_1;
    param_20 = _e287;
    param_21 = 2i;
    let _e288 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor2_ = _e288;
    let _e289 = sampledColor0_;
    let _e290 = frag_color0_;
    color0_ = (_e289 * _e290);
    if override_type_3_2 {
        let _e292 = sampledColor1_;
        let _e293 = frag_color1_;
        color1_ = (_e292 * _e293);
        let _e295 = sampledColor2_;
        let _e296 = frag_color2_;
        color2_ = (_e295 * _e296);
        let _e298 = color0_;
        let _e300 = color1_;
        let _e303 = color2_;
        let _e305 = ((_e298.xyz + _e300.xyz) + _e303.xyz);
        let _e307 = color0_[3u];
        let _e309 = color1_[3u];
        let _e312 = color2_[3u];
        base = vec4<f32>(_e305.x, _e305.y, _e305.z, ((_e307 * _e309) * _e312));
    } else {
        if override_type_3_3 {
            let _e318 = sampledColor1_;
            let _e319 = frag_color1_;
            color1_1 = (_e318 * _e319);
            let _e321 = sampledColor2_;
            let _e322 = frag_color2_;
            color2_1 = (_e321 * _e322);
            let _e325 = color0_[3u];
            let _e326 = color0_;
            color0_ = (_e326 * _e325);
            let _e329 = color1_1[3u];
            let _e330 = color1_1;
            color1_1 = (_e330 * _e329);
            let _e333 = color2_1[3u];
            let _e334 = color2_1;
            color2_1 = (_e334 * _e333);
            let _e336 = color0_;
            let _e338 = color1_1;
            let _e341 = color2_1;
            let _e343 = ((_e336.xyz + _e338.xyz) + _e341.xyz);
            let _e345 = color0_[3u];
            let _e347 = color1_1[3u];
            let _e350 = color2_1[3u];
            base = vec4<f32>(_e343.x, _e343.y, _e343.z, ((_e345 * _e347) * _e350));
        } else {
            if override_type_3_4 {
                let _e356 = sampledColor1_;
                let _e357 = frag_color1_;
                color1_2 = (_e356 * _e357);
                let _e359 = sampledColor2_;
                let _e360 = frag_color2_;
                color2_2 = (_e359 * _e360);
                let _e363 = color0_[3u];
                let _e365 = color0_;
                color0_ = (_e365 * (1f - _e363));
                let _e368 = color1_2[3u];
                let _e370 = color1_2;
                color1_2 = (_e370 * (1f - _e368));
                let _e373 = color2_2[3u];
                let _e375 = color2_2;
                color2_2 = (_e375 * (1f - _e373));
                let _e377 = color0_;
                let _e379 = color1_2;
                let _e382 = color2_2;
                let _e384 = ((_e377.xyz + _e379.xyz) + _e382.xyz);
                let _e386 = color0_[3u];
                let _e388 = color1_2[3u];
                let _e391 = color2_2[3u];
                base = vec4<f32>(_e384.x, _e384.y, _e384.z, ((_e386 * _e388) * _e391));
            } else {
                if override_type_3_5 {
                    let _e397 = sampledColor1_;
                    let _e398 = frag_color1_;
                    color1_3 = (_e397 * _e398);
                    let _e400 = sampledColor2_;
                    let _e401 = frag_color2_;
                    color2_3 = (_e400 * _e401);
                    let _e403 = color0_;
                    let _e404 = color1_3;
                    let _e406 = color1_3[3u];
                    let _e409 = color2_3;
                    let _e411 = color2_3[3u];
                    base = mix(mix(_e403, _e404, vec4(_e406)), _e409, vec4(_e411));
                } else {
                    if override_type_3_6 {
                        let _e414 = sampledColor1_;
                        let _e415 = frag_color1_;
                        color1_4 = (_e414 * _e415);
                        let _e417 = sampledColor2_;
                        let _e418 = frag_color2_;
                        color2_4 = (_e417 * _e418);
                        let _e420 = color2_4;
                        let _e421 = color1_4;
                        let _e422 = color0_;
                        let _e424 = color1_4[3u];
                        let _e428 = color2_4[3u];
                        base = mix(_e420, mix(_e421, _e422, vec4(_e424)), vec4(_e428));
                    } else {
                        if override_type_3_7 {
                            let _e431 = sampledColor1_;
                            let _e432 = frag_color1_;
                            color1_5 = (_e431 * _e432);
                            let _e434 = sampledColor2_;
                            let _e435 = frag_color2_;
                            color2_5 = (_e434 * _e435);
                            let _e437 = color2_5;
                            let _e439 = color2_5[3u];
                            let _e442 = color1_5;
                            let _e444 = color1_5[3u];
                            let _e448 = color0_;
                            base = (((_e437 + vec4(_e439)) * (_e442 + vec4(_e444))) * _e448);
                        } else {
                            let _e450 = sampledColor1_;
                            let _e451 = frag_color1_;
                            color1_6 = (_e450 * _e451);
                            let _e453 = sampledColor2_;
                            let _e454 = frag_color2_;
                            color2_6 = (_e453 * _e454);
                            let _e456 = color0_;
                            let _e458 = color1_6;
                            let _e461 = color2_6;
                            let _e463 = ((_e456.xyz * _e458.xyz) * _e461.xyz);
                            base[0u] = _e463.x;
                            base[1u] = _e463.y;
                            base[2u] = _e463.z;
                            let _e471 = color0_[3u];
                            let _e473 = color1_6[3u];
                            let _e476 = color2_6[3u];
                            base[3u] = ((_e471 * _e473) * _e476);
                        }
                    }
                }
            }
        }
    }
    phi_1214_ = override_type_3_8;
    if override_type_3_8 {
        let _e480 = unnamed.worldLightParams;
        phi_1214_ = any((_e480.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e485 = phi_1214_;
    if _e485 {
        let _e488 = unnamed.worldLightParams[1u];
        wetness = clamp(_e488, 0f, 1f);
        let _e492 = unnamed.worldLightParams[2u];
        frost = clamp(_e492, 0f, 1f);
        let _e494 = base;
        luminance = dot(_e494.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e497 = wetness;
        let _e499 = base;
        let _e501 = (_e499.xyz * mix(1f, 0.82f, _e497));
        base[0u] = _e501.x;
        base[1u] = _e501.y;
        base[2u] = _e501.z;
        let _e508 = base;
        let _e510 = luminance;
        let _e512 = luminance;
        let _e514 = luminance;
        let _e516 = frost;
        let _e519 = mix(_e508.xyz, vec3<f32>((_e510 * 0.88f), (_e512 * 0.94f), _e514), vec3((_e516 * 0.55f)));
        base[0u] = _e519.x;
        base[1u] = _e519.y;
        base[2u] = _e519.z;
    }
    let _e528 = unnamed.materialFactors[0u];
    if (_e528 >= 0f) {
        let _e531 = unnamed.materialBaseColor;
        let _e532 = base;
        base = (_e532 * _e531);
    }
    let _e534 = color0_;
    let _e537 = unnamed.emissionRadiance;
    let _e540 = base;
    let _e542 = (_e540.xyz + (_e534.xyz * _e537.xyz));
    base[0u] = _e542.x;
    base[1u] = _e542.y;
    base[2u] = _e542.z;
    let _e549 = wired_advanced_fog_enabled_u0028_();
    if _e549 {
        let _e550 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e550;
        if override_type_3_9 {
            let _e551 = fogAmount;
            let _e553 = base;
            let _e555 = (_e553.xyz * (1f - _e551));
            base[0u] = _e555.x;
            base[1u] = _e555.y;
            base[2u] = _e555.z;
        } else {
            if override_type_3_10 {
                let _e562 = fogAmount;
                let _e564 = base;
                base = (_e564 * (1f - _e562));
            } else {
                if override_type_3_11 {
                    let _e566 = fogAmount;
                    let _e569 = base[3u];
                    base[3u] = (_e569 * (1f - _e566));
                } else {
                    let _e572 = base;
                    let _e575 = unnamed.advancedFogColorDensity;
                    let _e577 = fogAmount;
                    let _e579 = mix(_e572.xyz, _e575.xyz, vec3(_e577));
                    base[0u] = _e579.x;
                    base[1u] = _e579.y;
                    base[2u] = _e579.z;
                }
            }
        }
    } else {
        if override_type_3_12 {
            let _e586 = base;
            let _e589 = fog[3u];
            let _e591 = (_e586.xyz * (1f - _e589));
            base[0u] = _e591.x;
            base[1u] = _e591.y;
            base[2u] = _e591.z;
        } else {
            if override_type_3_13 {
                let _e598 = base;
                let _e600 = fog[3u];
                base = (_e598 * (1f - _e600));
            } else {
                if override_type_3_14 {
                    let _e604 = base[3u];
                    let _e606 = fog[3u];
                    base[3u] = (_e604 * (1f - _e606));
                } else {
                    let _e610 = base;
                    let _e611 = fog;
                    let _e613 = fog[3u];
                    base = mix(_e610, _e611, vec4(_e613));
                }
            }
        }
    }
    if override_type_3_15 {
        let _e617 = base[3u];
        if (_e617 == 0f) {
            discard;
        }
    } else {
        if override_type_3_16 {
            let _e619 = base;
            let _e621 = base;
            if (dot(_e619.xyz, _e621.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e625 = base;
    out_color = _e625;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e17 = out_color;
    return _e17;
}
