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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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

    let _e127 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e127 + 0.5f));
    let _e132 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e134 = fogType;
    let _e137 = fogType;
    return (((_e132 > 0.5f) && (_e134 >= 1i)) && (_e137 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e127 = wired_advanced_fog_enabled_u0028_();
    if !(_e127) {
        return 0f;
    }
    let _e130 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e130, 0.000001f));
    let _e135 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e135 + 0.5f));
    let _e138 = fogType_1;
    if (_e138 == 1i) {
        let _e142 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e142 <= 0f) {
            return 0f;
        }
        let _e144 = viewDepth;
        let _e147 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e144 / _e147), 0f, 1f);
    }
    let _e152 = unnamed.advancedFogColorDensity[3u];
    let _e154 = viewDepth;
    opticalDepth = (max(_e152, 0f) * _e154);
    let _e156 = fogType_1;
    if (_e156 == 2i) {
        let _e158 = opticalDepth;
        return clamp((1f - exp(-(_e158))), 0f, 1f);
    }
    let _e163 = opticalDepth;
    let _e164 = opticalDepth;
    return clamp((1f - exp(-((_e163 * _e164)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e127 = (*rgb);
    let _e130 = unnamed.worldLightParams[0u];
    boosted = (_e127 * _e130);
    let _e133 = boosted[0u];
    let _e135 = boosted[1u];
    let _e137 = boosted[2u];
    peak = max(_e133, max(_e135, _e137));
    let _e140 = peak;
    if (_e140 > 1f) {
        let _e142 = peak;
        let _e143 = boosted;
        boosted = (_e143 / vec3(_e142));
    }
    let _e146 = boosted;
    return _e146;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e128 = (*c);
    (*c) = max(_e128, vec3<f32>(0f, 0f, 0f));
    let _e130 = (*c);
    cutoff = (_e130 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e132 = (*c);
    lo = (_e132 / vec3(12.92f));
    let _e135 = (*c);
    hi = pow(((_e135 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e140 = hi;
    let _e141 = lo;
    let _e142 = cutoff;
    return mix(_e140, _e141, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e142));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e130 = (*role);
    let _e132 = (*role);
    let _e137 = unnamed.packed_indices[(_e130 / 4u)][(_e132 % 4u)];
    let _e140 = (*role);
    let _e142 = (*role);
    let _e147 = unnamed.packed_indices[(_e140 / 4u)][(_e142 % 4u)];
    let _e152 = (*uv);
    let _e153 = textureSample(wired_bindless_images[(_e137 & 4095u)], wired_bindless_samplers[((_e147 >> bitcast<u32>(12i)) & 255u)], _e152);
    c_1 = _e153;
    let _e154 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e154))) == 0i) {
        let _e159 = c_1;
        param = _e159.xyz;
        let _e161 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e161.x;
        c_1[1u] = _e161.y;
        c_1[2u] = _e161.z;
    }
    let _e168 = (*slot);
    if (lightmap_slot == (_e168 + 1i)) {
        let _e171 = c_1;
        param_1 = _e171.xyz;
        let _e173 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e173.x;
        c_1[1u] = _e173.y;
        c_1[2u] = _e173.z;
    }
    let _e180 = c_1;
    return _e180;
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

    let _e192 = (*lower);
    lo_1 = _e192.xyz;
    let _e194 = (*upper);
    hi_1 = _e194.xyz;
    let _e196 = (*ray);
    let _e199 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e196)) / max(abs(_e199), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e203 = lo_1;
    let _e204 = (*eye);
    let _e206 = inv;
    a = ((_e203 - _e204) * _e206);
    let _e208 = hi_1;
    let _e209 = (*eye);
    let _e211 = inv;
    b = ((_e208 - _e209) * _e211);
    let _e213 = a;
    let _e214 = b;
    nearT = min(_e213, _e214);
    let _e216 = a;
    let _e217 = b;
    farT = max(_e216, _e217);
    let _e220 = nearT[0u];
    let _e222 = nearT[1u];
    let _e224 = nearT[2u];
    enter = max(0f, max(_e220, max(_e222, _e224)));
    let _e229 = farT[0u];
    let _e231 = farT[1u];
    let _e233 = farT[2u];
    leave = min(1f, min(_e229, min(_e231, _e233)));
    let _e237 = leave;
    let _e238 = enter;
    if (_e237 <= _e238) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e241 = (*lower)[3u];
    let _e243 = scale;
    p = floor((vec4(_e241) / _e243));
    let _e247 = (*upper)[3u];
    let _e249 = scale;
    q = floor((vec4(_e247) / _e249));
    let _e252 = p;
    let _e253 = p;
    p = ((_e252 - (floor((_e253 / vec4(64f))) * 64f)) / vec4(63f));
    let _e261 = q;
    let _e262 = q;
    q = ((_e261 - (floor((_e262 / vec4(64f))) * 64f)) / vec4(63f));
    let _e270 = hi_1;
    let _e271 = lo_1;
    extent = ((_e270 - _e271) + vec3<f32>(0f, 0f, 128f));
    let _e274 = lo_1;
    let _e275 = p;
    let _e277 = extent;
    lightA = (_e274 + (_e275.xyz * _e277));
    let _e280 = lo_1;
    let _e281 = q;
    let _e283 = extent;
    lightB = (_e280 + (_e281.xyz * _e283));
    let _e287 = hi_1[2u];
    let _e289 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e287 - _e289) * 0.4f)));
    let _e294 = (*ray);
    distanceToSurface = max(length(_e294), 0.0001f);
    let _e297 = (*ray);
    let _e298 = distanceToSurface;
    direction = (_e297 / vec3(_e298));
    let _e301 = leave;
    let _e302 = enter;
    strideT = ((_e301 - _e302) * 0.25f);
    let _e305 = distanceToSurface;
    let _e306 = strideT;
    let _e308 = (*extinction);
    stepStops = ((_e305 * _e306) * _e308);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e310 = lo_1;
    let _e311 = (*lamp);
    let _e314 = (*lamp)[3u];
    gridLo = max(_e310, (_e311.xyz - vec3(_e314)));
    let _e318 = hi_1;
    let _e319 = (*lamp);
    let _e322 = (*lamp)[3u];
    gridHi = min(_e318, (_e319.xyz + vec3(_e322)));
    let _e326 = gridHi;
    let _e327 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e326 - _e327), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e331 = i;
        if (_e331 < 4i) {
            let _e333 = (*eye);
            let _e334 = (*ray);
            let _e335 = enter;
            let _e336 = i;
            let _e339 = strideT;
            pos = (_e333 + (_e334 * (_e335 + ((f32(_e336) + 0.5f) * _e339))));
            let _e345 = hi_1[2u];
            let _e347 = pos[2u];
            height = max((_e345 - _e347), 0f);
            let _e350 = pos;
            fold = sin(dot(_e350, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e353 = fold;
            let _e354 = pos;
            let _e356 = fold;
            strata = (_e353 * sin((dot(_e354, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e356)));
            let _e360 = height;
            let _e361 = strata;
            layer = max(0f, (_e360 * (1f + (0.32f * _e361))));
            let _e366 = edge;
            let _e367 = layer;
            let _e369 = height;
            let _e375 = strata;
            density = ((smoothstep(0f, _e366, _e367) * (0.78f + (0.42f * min((_e369 / 64f), 1f)))) * (1f + (0.22f * _e375)));
            let _e379 = transmission;
            let _e380 = stepStops;
            let _e382 = density;
            nextT = (_e379 * exp2((-(_e380) * _e382)));
            let _e386 = lightA;
            let _e387 = pos;
            da = (_e386 - _e387);
            let _e389 = lightB;
            let _e390 = pos;
            db = (_e389 - _e390);
            let _e392 = da;
            let _e393 = da;
            fallA = (16384f / (16384f + dot(_e392, _e393)));
            let _e397 = db;
            let _e398 = db;
            fallB = (16384f / (16384f + dot(_e397, _e398)));
            let _e403 = p[3u];
            let _e404 = fallA;
            let _e406 = direction;
            let _e407 = da;
            let _e410 = fallA;
            let _e417 = q[3u];
            let _e418 = fallB;
            let _e420 = direction;
            let _e421 = db;
            let _e424 = fallB;
            direct = (((_e403 * _e404) * (1f + (((0.65f * dot(_e406, _e407)) * sqrt(_e410)) / 128f))) + ((_e417 * _e418) * (1f + (((0.65f * dot(_e420, _e421)) * sqrt(_e424)) / 128f))));
            let _e432 = p[3u];
            let _e434 = q[3u];
            let _e438 = direct;
            source = ((1f - (0.12f * max(_e432, _e434))) + (1.1f * _e438));
            let _e441 = transmission;
            let _e442 = nextT;
            let _e444 = source;
            let _e446 = scatter;
            scatter = (_e446 + ((_e441 - _e442) * _e444));
            let _e448 = (*lamp);
            let _e450 = pos;
            toLamp = (_e448.xyz - _e450);
            let _e452 = toLamp;
            let _e453 = toLamp;
            d2_ = dot(_e452, _e453);
            let _e456 = (*lamp)[3u];
            let _e457 = (_e456 > 0f);
            phi_648_ = _e457;
            if _e457 {
                let _e458 = d2_;
                let _e460 = (*lamp)[3u];
                let _e462 = (*lamp)[3u];
                phi_648_ = (_e458 < (_e460 * _e462));
            }
            let _e466 = phi_648_;
            if _e466 {
                let _e467 = pos;
                let _e468 = gridLo;
                let _e470 = gridScale;
                uv_1 = clamp((((_e467 - _e468) * _e470) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e474 = uv_1;
                cell = min(floor(_e474), vec3<f32>(6f, 6f, 1f));
                let _e477 = uv_1;
                let _e478 = cell;
                w = (_e477 - _e478);
                let _e481 = cell[0u];
                x = i32(_e481);
                let _e483 = x;
                if (_e483 < 4i) {
                    let _e485 = x;
                    let _e488 = (*maskA)[(_e485 & 3i)];
                    local = _e488;
                } else {
                    let _e489 = x;
                    let _e492 = (*maskB)[(_e489 & 3i)];
                    local = _e492;
                }
                let _e493 = local;
                a0_ = _e493;
                let _e494 = x;
                if (_e494 < 3i) {
                    let _e496 = x;
                    let _e500 = (*maskA)[((_e496 + 1i) & 3i)];
                    local_1 = _e500;
                } else {
                    let _e501 = x;
                    let _e505 = (*maskB)[((_e501 + 1i) & 3i)];
                    local_1 = _e505;
                }
                let _e506 = local_1;
                a1_ = _e506;
                let _e507 = a0_;
                let _e508 = a1_;
                let _e509 = a0_;
                let _e510 = a1_;
                let _e513 = cell[1u];
                let _e516 = cell[2u];
                packedBits = ((vec4<f32>(_e507, _e508, _e509, _e510) * exp2((-(_e513) - (8f * _e516)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e522 = packedBits;
                bits = floor(_e522);
                let _e524 = bits;
                shifted = floor((_e524 * 0.5f));
                let _e527 = bits;
                let _e528 = shifted;
                let _e531 = shifted;
                let _e532 = shifted;
                let _e538 = w[1u];
                vis = mix((_e527 - (_e528 * 2f)), (_e531 - (floor((_e532 * 0.5f)) * 2f)), vec4(_e538));
                let _e541 = vis;
                let _e543 = vis;
                let _e546 = w[0u];
                slices = mix(_e541.xz, _e543.yw, vec2(_e546));
                let _e550 = slices[0u];
                let _e552 = slices[1u];
                let _e554 = w[2u];
                visibility = mix(_e550, _e552, _e554);
                let _e556 = d2_;
                let _e558 = (*lamp)[3u];
                let _e560 = (*lamp)[3u];
                radial = (1f - (_e556 / (_e558 * _e560)));
                let _e564 = direction;
                let _e565 = toLamp;
                let _e567 = d2_;
                mu = (dot(_e564, _e565) / sqrt((_e567 + 64f)));
                let _e571 = mu;
                denom = (1.2025f - (0.9f * _e571));
                let _e574 = denom;
                let _e575 = denom;
                phase = (0.7975f / (_e574 * sqrt(_e575)));
                let _e579 = transmission;
                let _e580 = nextT;
                let _e582 = visibility;
                let _e584 = radial;
                let _e586 = radial;
                let _e588 = phase;
                let _e590 = shaft;
                shaft = (_e590 + (((((_e579 - _e580) * _e582) * _e584) * _e586) * _e588));
            }
            let _e592 = nextT;
            transmission = _e592;
            continue;
        } else {
            break;
        }
        continuing {
            let _e593 = i;
            i = (_e593 + 1i);
        }
    }
    let _e595 = transmission;
    let _e596 = scatter;
    let _e597 = shaft;
    return vec3<f32>(_e595, _e596, _e597);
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
    var fogAmount: f32;
    var phi_1014_: bool;

    let _e155 = unnamed.fogEyeT[3u];
    if (_e155 > 0f) {
        let _e157 = fog_tex_coord_1;
        let _e159 = unnamed.fogEyeT;
        let _e163 = unnamed.fogEyeT;
        param_2 = _e163.xyz;
        param_3 = (_e157 - _e159.xyz);
        let _e166 = unnamed.fogDistanceVector;
        param_4 = _e166;
        let _e168 = unnamed.fogDepthVector;
        param_5 = _e168;
        let _e171 = unnamed.fogEyeT[3u];
        param_6 = _e171;
        let _e173 = unnamed.fogLamp;
        param_7 = _e173;
        let _e175 = unnamed.fogMaskA;
        param_8 = _e175;
        let _e177 = unnamed.fogMaskB;
        param_9 = _e177;
        let _e178 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e178;
        let _e180 = transfer[0u];
        opacity = (1f - _e180);
        let _e183 = unnamed.fogColor;
        let _e186 = transfer[1u];
        let _e189 = unnamed.fogRgb;
        let _e192 = transfer[2u];
        let _e195 = opacity;
        let _e198 = (((_e183.xyz * _e186) + (_e189.xyz * _e192)) / vec3(max(_e195, 0.000001f)));
        let _e199 = opacity;
        let _e202 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e198.x, _e198.y, _e198.z, (_e199 * _e202));
    } else {
        let _e211 = unnamed.packed_indices[0i][3u];
        let _e217 = unnamed.packed_indices[0i][3u];
        let _e222 = fog_tex_coord_1;
        let _e224 = textureSample(wired_bindless_images[(_e211 & 4095u)], wired_bindless_samplers[((_e217 >> bitcast<u32>(12i)) & 255u)], _e222.xy);
        let _e226 = unnamed.fogColor;
        fog = (_e224 * _e226);
    }
    param_10 = 0u;
    let _e228 = frag_tex_coord0_1;
    param_11 = _e228;
    param_12 = 0i;
    let _e229 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e229;
    param_13 = 1u;
    let _e230 = frag_tex_coord1_1;
    param_14 = _e230;
    param_15 = 1i;
    let _e231 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e231;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e236 = sampledColor0_;
    let _e237 = frag_color;
    color0_ = (_e236 * _e237);
    if override_type_3_ {
        let _e239 = sampledColor1_;
        color1_ = _e239;
        let _e240 = color0_;
        let _e242 = color1_;
        let _e244 = (_e240.xyz + _e242.xyz);
        let _e246 = color0_[3u];
        let _e248 = color1_[3u];
        base = vec4<f32>(_e244.x, _e244.y, _e244.z, (_e246 * _e248));
    } else {
        if override_type_3_1 {
            let _e254 = sampledColor1_;
            let _e255 = frag_color;
            color1_1 = (_e254 * _e255);
            let _e257 = color0_;
            let _e259 = color1_1;
            let _e261 = (_e257.xyz + _e259.xyz);
            let _e263 = color0_[3u];
            let _e265 = color1_1[3u];
            base = vec4<f32>(_e261.x, _e261.y, _e261.z, (_e263 * _e265));
        } else {
            let _e271 = sampledColor1_;
            let _e272 = frag_color;
            color1_2 = (_e271 * _e272);
            let _e274 = color0_;
            let _e276 = color1_2;
            let _e278 = (_e274.xyz * _e276.xyz);
            base[0u] = _e278.x;
            base[1u] = _e278.y;
            base[2u] = _e278.z;
            let _e286 = color0_[3u];
            let _e288 = color1_2[3u];
            base[3u] = (_e286 * _e288);
        }
    }
    phi_1014_ = override_type_3_2;
    if override_type_3_2 {
        let _e292 = unnamed.worldLightParams;
        phi_1014_ = any((_e292.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e297 = phi_1014_;
    if _e297 {
        let _e300 = unnamed.worldLightParams[1u];
        wetness = clamp(_e300, 0f, 1f);
        let _e304 = unnamed.worldLightParams[2u];
        frost = clamp(_e304, 0f, 1f);
        let _e306 = base;
        luminance = dot(_e306.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e309 = wetness;
        let _e311 = base;
        let _e313 = (_e311.xyz * mix(1f, 0.82f, _e309));
        base[0u] = _e313.x;
        base[1u] = _e313.y;
        base[2u] = _e313.z;
        let _e320 = base;
        let _e322 = luminance;
        let _e324 = luminance;
        let _e326 = luminance;
        let _e328 = frost;
        let _e331 = mix(_e320.xyz, vec3<f32>((_e322 * 0.88f), (_e324 * 0.94f), _e326), vec3((_e328 * 0.55f)));
        base[0u] = _e331.x;
        base[1u] = _e331.y;
        base[2u] = _e331.z;
    }
    let _e340 = unnamed.materialFactors[0u];
    if (_e340 >= 0f) {
        let _e343 = unnamed.materialBaseColor;
        let _e344 = base;
        base = (_e344 * _e343);
    }
    let _e346 = color0_;
    let _e349 = unnamed.emissionRadiance;
    let _e352 = base;
    let _e354 = (_e352.xyz + (_e346.xyz * _e349.xyz));
    base[0u] = _e354.x;
    base[1u] = _e354.y;
    base[2u] = _e354.z;
    let _e361 = wired_advanced_fog_enabled_u0028_();
    if _e361 {
        let _e362 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e362;
        if override_type_3_3 {
            let _e363 = fogAmount;
            let _e365 = base;
            let _e367 = (_e365.xyz * (1f - _e363));
            base[0u] = _e367.x;
            base[1u] = _e367.y;
            base[2u] = _e367.z;
        } else {
            if override_type_3_4 {
                let _e374 = fogAmount;
                let _e376 = base;
                base = (_e376 * (1f - _e374));
            } else {
                if override_type_3_5 {
                    let _e378 = fogAmount;
                    let _e381 = base[3u];
                    base[3u] = (_e381 * (1f - _e378));
                } else {
                    let _e384 = base;
                    let _e387 = unnamed.advancedFogColorDensity;
                    let _e389 = fogAmount;
                    let _e391 = mix(_e384.xyz, _e387.xyz, vec3(_e389));
                    base[0u] = _e391.x;
                    base[1u] = _e391.y;
                    base[2u] = _e391.z;
                }
            }
        }
    } else {
        if override_type_3_6 {
            let _e398 = base;
            let _e401 = fog[3u];
            let _e403 = (_e398.xyz * (1f - _e401));
            base[0u] = _e403.x;
            base[1u] = _e403.y;
            base[2u] = _e403.z;
        } else {
            if override_type_3_7 {
                let _e410 = base;
                let _e412 = fog[3u];
                base = (_e410 * (1f - _e412));
            } else {
                if override_type_3_8 {
                    let _e416 = base[3u];
                    let _e418 = fog[3u];
                    base[3u] = (_e416 * (1f - _e418));
                } else {
                    let _e422 = base;
                    let _e423 = fog;
                    let _e425 = fog[3u];
                    base = mix(_e422, _e423, vec4(_e425));
                }
            }
        }
    }
    if override_type_3_9 {
        let _e429 = base[3u];
        if (_e429 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e431 = base;
            let _e433 = base;
            if (dot(_e431.xyz, _e433.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e437 = base;
    out_color = _e437;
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
