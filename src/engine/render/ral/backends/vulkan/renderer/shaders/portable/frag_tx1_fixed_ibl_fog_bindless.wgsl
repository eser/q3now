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
override override_type_3_: bool = (lightmap_slot == 1i);
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_3_1: bool = (tex_mode == 1i);
override override_type_3_2: bool = (tex_mode == 2i);
override override_type_3_3: bool = (lightmap_slot != 0i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_4: bool = (ibl_enabled != 0i);
override override_type_3_5: bool = (ibl_enabled == 1i);
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> ibl_N_1: vec3<f32>;
var<private> ibl_V_1: vec3<f32>;
@group(2) @binding(6)
var previousRadianceCube: texture_cube<f32>;
@group(2) @binding(38)
var previousRadianceCube_sampler: sampler;
@group(2) @binding(3)
var radianceCube: texture_cube<f32>;
@group(2) @binding(35)
var radianceCube_sampler: sampler;
@group(2) @binding(1)
var brdfLut: texture_2d<f32>;
@group(2) @binding(33)
var brdfLut_sampler: sampler;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e148 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e148 + 0.5f));
    let _e153 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e155 = fogType;
    let _e158 = fogType;
    return (((_e153 > 0.5f) && (_e155 >= 1i)) && (_e158 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e148 = wired_advanced_fog_enabled_u0028_();
    if !(_e148) {
        return 0f;
    }
    let _e151 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e151, 0.000001f));
    let _e156 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e156 + 0.5f));
    let _e159 = fogType_1;
    if (_e159 == 1i) {
        let _e163 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e163 <= 0f) {
            return 0f;
        }
        let _e165 = viewDepth;
        let _e168 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e165 / _e168), 0f, 1f);
    }
    let _e173 = unnamed.advancedFogColorDensity[3u];
    let _e175 = viewDepth;
    opticalDepth = (max(_e173, 0f) * _e175);
    let _e177 = fogType_1;
    if (_e177 == 2i) {
        let _e179 = opticalDepth;
        return clamp((1f - exp(-(_e179))), 0f, 1f);
    }
    let _e184 = opticalDepth;
    let _e185 = opticalDepth;
    return clamp((1f - exp(-((_e184 * _e185)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e151 = (*cosTheta);
    t = (1f - _e151);
    let _e153 = t;
    let _e154 = t;
    t2_ = (_e153 * _e154);
    let _e156 = (*roughness);
    let _e159 = (*F0_);
    Fmax = max(vec3((1f - _e156)), _e159);
    let _e161 = (*F0_);
    let _e162 = Fmax;
    let _e163 = (*F0_);
    let _e165 = t2_;
    let _e166 = t2_;
    let _e168 = t;
    return (_e161 + ((_e162 - _e163) * ((_e165 * _e166) * _e168)));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e148 = (*rgb);
    let _e151 = unnamed.worldLightParams[0u];
    boosted = (_e148 * _e151);
    let _e154 = boosted[0u];
    let _e156 = boosted[1u];
    let _e158 = boosted[2u];
    peak = max(_e154, max(_e156, _e158));
    let _e161 = peak;
    if (_e161 > 1f) {
        let _e163 = peak;
        let _e164 = boosted;
        boosted = (_e164 / vec3(_e163));
    }
    let _e167 = boosted;
    return _e167;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e149 = (*c);
    (*c) = max(_e149, vec3<f32>(0f, 0f, 0f));
    let _e151 = (*c);
    cutoff = (_e151 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e153 = (*c);
    lo = (_e153 / vec3(12.92f));
    let _e156 = (*c);
    hi = pow(((_e156 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e161 = hi;
    let _e162 = lo;
    let _e163 = cutoff;
    return mix(_e161, _e162, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e163));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e151 = (*role);
    let _e153 = (*role);
    let _e158 = unnamed.packed_indices[(_e151 / 4u)][(_e153 % 4u)];
    let _e161 = (*role);
    let _e163 = (*role);
    let _e168 = unnamed.packed_indices[(_e161 / 4u)][(_e163 % 4u)];
    let _e173 = (*uv);
    let _e174 = textureSample(wired_bindless_images[(_e158 & 4095u)], wired_bindless_samplers[((_e168 >> bitcast<u32>(12i)) & 255u)], _e173);
    c_1 = _e174;
    let _e175 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e175))) == 0i) {
        let _e180 = c_1;
        param = _e180.xyz;
        let _e182 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e182.x;
        c_1[1u] = _e182.y;
        c_1[2u] = _e182.z;
    }
    let _e189 = (*slot);
    if (lightmap_slot == (_e189 + 1i)) {
        let _e192 = c_1;
        param_1 = _e192.xyz;
        let _e194 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e194.x;
        c_1[1u] = _e194.y;
        c_1[2u] = _e194.z;
    }
    let _e201 = c_1;
    return _e201;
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
    var phi_680_: bool;

    let _e213 = (*lower);
    lo_1 = _e213.xyz;
    let _e215 = (*upper);
    hi_1 = _e215.xyz;
    let _e217 = (*ray);
    let _e220 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e217)) / max(abs(_e220), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e224 = lo_1;
    let _e225 = (*eye);
    let _e227 = inv;
    a = ((_e224 - _e225) * _e227);
    let _e229 = hi_1;
    let _e230 = (*eye);
    let _e232 = inv;
    b = ((_e229 - _e230) * _e232);
    let _e234 = a;
    let _e235 = b;
    nearT = min(_e234, _e235);
    let _e237 = a;
    let _e238 = b;
    farT = max(_e237, _e238);
    let _e241 = nearT[0u];
    let _e243 = nearT[1u];
    let _e245 = nearT[2u];
    enter = max(0f, max(_e241, max(_e243, _e245)));
    let _e250 = farT[0u];
    let _e252 = farT[1u];
    let _e254 = farT[2u];
    leave = min(1f, min(_e250, min(_e252, _e254)));
    let _e258 = leave;
    let _e259 = enter;
    if (_e258 <= _e259) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e262 = (*lower)[3u];
    let _e264 = scale;
    p = floor((vec4(_e262) / _e264));
    let _e268 = (*upper)[3u];
    let _e270 = scale;
    q = floor((vec4(_e268) / _e270));
    let _e273 = p;
    let _e274 = p;
    p = ((_e273 - (floor((_e274 / vec4(64f))) * 64f)) / vec4(63f));
    let _e282 = q;
    let _e283 = q;
    q = ((_e282 - (floor((_e283 / vec4(64f))) * 64f)) / vec4(63f));
    let _e291 = hi_1;
    let _e292 = lo_1;
    extent = ((_e291 - _e292) + vec3<f32>(0f, 0f, 128f));
    let _e295 = lo_1;
    let _e296 = p;
    let _e298 = extent;
    lightA = (_e295 + (_e296.xyz * _e298));
    let _e301 = lo_1;
    let _e302 = q;
    let _e304 = extent;
    lightB = (_e301 + (_e302.xyz * _e304));
    let _e308 = hi_1[2u];
    let _e310 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e308 - _e310) * 0.4f)));
    let _e315 = (*ray);
    distanceToSurface = max(length(_e315), 0.0001f);
    let _e318 = (*ray);
    let _e319 = distanceToSurface;
    direction = (_e318 / vec3(_e319));
    let _e322 = leave;
    let _e323 = enter;
    strideT = ((_e322 - _e323) * 0.25f);
    let _e326 = distanceToSurface;
    let _e327 = strideT;
    let _e329 = (*extinction);
    stepStops = ((_e326 * _e327) * _e329);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e331 = lo_1;
    let _e332 = (*lamp);
    let _e335 = (*lamp)[3u];
    gridLo = max(_e331, (_e332.xyz - vec3(_e335)));
    let _e339 = hi_1;
    let _e340 = (*lamp);
    let _e343 = (*lamp)[3u];
    gridHi = min(_e339, (_e340.xyz + vec3(_e343)));
    let _e347 = gridHi;
    let _e348 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e347 - _e348), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e352 = i;
        if (_e352 < 4i) {
            let _e354 = (*eye);
            let _e355 = (*ray);
            let _e356 = enter;
            let _e357 = i;
            let _e360 = strideT;
            pos = (_e354 + (_e355 * (_e356 + ((f32(_e357) + 0.5f) * _e360))));
            let _e366 = hi_1[2u];
            let _e368 = pos[2u];
            height = max((_e366 - _e368), 0f);
            let _e371 = pos;
            fold = sin(dot(_e371, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e374 = fold;
            let _e375 = pos;
            let _e377 = fold;
            strata = (_e374 * sin((dot(_e375, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e377)));
            let _e381 = height;
            let _e382 = strata;
            layer = max(0f, (_e381 * (1f + (0.32f * _e382))));
            let _e387 = edge;
            let _e388 = layer;
            let _e390 = height;
            let _e396 = strata;
            density = ((smoothstep(0f, _e387, _e388) * (0.78f + (0.42f * min((_e390 / 64f), 1f)))) * (1f + (0.22f * _e396)));
            let _e400 = transmission;
            let _e401 = stepStops;
            let _e403 = density;
            nextT = (_e400 * exp2((-(_e401) * _e403)));
            let _e407 = lightA;
            let _e408 = pos;
            da = (_e407 - _e408);
            let _e410 = lightB;
            let _e411 = pos;
            db = (_e410 - _e411);
            let _e413 = da;
            let _e414 = da;
            fallA = (16384f / (16384f + dot(_e413, _e414)));
            let _e418 = db;
            let _e419 = db;
            fallB = (16384f / (16384f + dot(_e418, _e419)));
            let _e424 = p[3u];
            let _e425 = fallA;
            let _e427 = direction;
            let _e428 = da;
            let _e431 = fallA;
            let _e438 = q[3u];
            let _e439 = fallB;
            let _e441 = direction;
            let _e442 = db;
            let _e445 = fallB;
            direct = (((_e424 * _e425) * (1f + (((0.65f * dot(_e427, _e428)) * sqrt(_e431)) / 128f))) + ((_e438 * _e439) * (1f + (((0.65f * dot(_e441, _e442)) * sqrt(_e445)) / 128f))));
            let _e453 = p[3u];
            let _e455 = q[3u];
            let _e459 = direct;
            source = ((1f - (0.12f * max(_e453, _e455))) + (1.1f * _e459));
            let _e462 = transmission;
            let _e463 = nextT;
            let _e465 = source;
            let _e467 = scatter;
            scatter = (_e467 + ((_e462 - _e463) * _e465));
            let _e469 = (*lamp);
            let _e471 = pos;
            toLamp = (_e469.xyz - _e471);
            let _e473 = toLamp;
            let _e474 = toLamp;
            d2_ = dot(_e473, _e474);
            let _e477 = (*lamp)[3u];
            let _e478 = (_e477 > 0f);
            phi_680_ = _e478;
            if _e478 {
                let _e479 = d2_;
                let _e481 = (*lamp)[3u];
                let _e483 = (*lamp)[3u];
                phi_680_ = (_e479 < (_e481 * _e483));
            }
            let _e487 = phi_680_;
            if _e487 {
                let _e488 = pos;
                let _e489 = gridLo;
                let _e491 = gridScale;
                uv_1 = clamp((((_e488 - _e489) * _e491) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e495 = uv_1;
                cell = min(floor(_e495), vec3<f32>(6f, 6f, 1f));
                let _e498 = uv_1;
                let _e499 = cell;
                w = (_e498 - _e499);
                let _e502 = cell[0u];
                x = i32(_e502);
                let _e504 = x;
                if (_e504 < 4i) {
                    let _e506 = x;
                    let _e509 = (*maskA)[(_e506 & 3i)];
                    local = _e509;
                } else {
                    let _e510 = x;
                    let _e513 = (*maskB)[(_e510 & 3i)];
                    local = _e513;
                }
                let _e514 = local;
                a0_ = _e514;
                let _e515 = x;
                if (_e515 < 3i) {
                    let _e517 = x;
                    let _e521 = (*maskA)[((_e517 + 1i) & 3i)];
                    local_1 = _e521;
                } else {
                    let _e522 = x;
                    let _e526 = (*maskB)[((_e522 + 1i) & 3i)];
                    local_1 = _e526;
                }
                let _e527 = local_1;
                a1_ = _e527;
                let _e528 = a0_;
                let _e529 = a1_;
                let _e530 = a0_;
                let _e531 = a1_;
                let _e534 = cell[1u];
                let _e537 = cell[2u];
                packedBits = ((vec4<f32>(_e528, _e529, _e530, _e531) * exp2((-(_e534) - (8f * _e537)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e543 = packedBits;
                bits = floor(_e543);
                let _e545 = bits;
                shifted = floor((_e545 * 0.5f));
                let _e548 = bits;
                let _e549 = shifted;
                let _e552 = shifted;
                let _e553 = shifted;
                let _e559 = w[1u];
                vis = mix((_e548 - (_e549 * 2f)), (_e552 - (floor((_e553 * 0.5f)) * 2f)), vec4(_e559));
                let _e562 = vis;
                let _e564 = vis;
                let _e567 = w[0u];
                slices = mix(_e562.xz, _e564.yw, vec2(_e567));
                let _e571 = slices[0u];
                let _e573 = slices[1u];
                let _e575 = w[2u];
                visibility = mix(_e571, _e573, _e575);
                let _e577 = d2_;
                let _e579 = (*lamp)[3u];
                let _e581 = (*lamp)[3u];
                radial = (1f - (_e577 / (_e579 * _e581)));
                let _e585 = direction;
                let _e586 = toLamp;
                let _e588 = d2_;
                mu = (dot(_e585, _e586) / sqrt((_e588 + 64f)));
                let _e592 = mu;
                denom = (1.2025f - (0.9f * _e592));
                let _e595 = denom;
                let _e596 = denom;
                phase = (0.7975f / (_e595 * sqrt(_e596)));
                let _e600 = transmission;
                let _e601 = nextT;
                let _e603 = visibility;
                let _e605 = radial;
                let _e607 = radial;
                let _e609 = phase;
                let _e611 = shaft;
                shaft = (_e611 + (((((_e600 - _e601) * _e603) * _e605) * _e607) * _e609));
            }
            let _e613 = nextT;
            transmission = _e613;
            continue;
        } else {
            break;
        }
        continuing {
            let _e614 = i;
            i = (_e614 + 1i);
        }
    }
    let _e616 = transmission;
    let _e617 = scatter;
    let _e618 = shaft;
    return vec3<f32>(_e616, _e617, _e618);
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
    var materialAlbedo: vec3<f32>;
    var local_2: vec3<f32>;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var upward: f32;
    var snowCoverage: f32;
    var orm: vec3<f32>;
    var local_3: vec3<f32>;
    var ao: f32;
    var roughness_1: f32;
    var metalness: f32;
    var ibl_n: vec3<f32>;
    var ibl_v: vec3<f32>;
    var F0_1: vec3<f32>;
    var NdotV: f32;
    var F_amb: vec3<f32>;
    var param_16: f32;
    var param_17: vec3<f32>;
    var param_18: f32;
    var R: vec3<f32>;
    var environmentBlend: f32;
    var previousPrefiltered: vec3<f32>;
    var prefiltered: vec3<f32>;
    var currentPrefiltered: vec3<f32>;
    var local_4: vec3<f32>;
    var envBRDF: vec2<f32>;
    var specularIBL: vec3<f32>;
    var gtaoUV: vec2<f32>;
    var gtao_vis: f32;
    var fogAmount: f32;
    var phi_1057_: bool;

    let _e203 = unnamed.fogEyeT[3u];
    if (_e203 > 0f) {
        let _e205 = fog_tex_coord_1;
        let _e207 = unnamed.fogEyeT;
        let _e211 = unnamed.fogEyeT;
        param_2 = _e211.xyz;
        param_3 = (_e205 - _e207.xyz);
        let _e214 = unnamed.fogDistanceVector;
        param_4 = _e214;
        let _e216 = unnamed.fogDepthVector;
        param_5 = _e216;
        let _e219 = unnamed.fogEyeT[3u];
        param_6 = _e219;
        let _e221 = unnamed.fogLamp;
        param_7 = _e221;
        let _e223 = unnamed.fogMaskA;
        param_8 = _e223;
        let _e225 = unnamed.fogMaskB;
        param_9 = _e225;
        let _e226 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e226;
        let _e228 = transfer[0u];
        opacity = (1f - _e228);
        let _e231 = unnamed.fogColor;
        let _e234 = transfer[1u];
        let _e237 = unnamed.fogRgb;
        let _e240 = transfer[2u];
        let _e243 = opacity;
        let _e246 = (((_e231.xyz * _e234) + (_e237.xyz * _e240)) / vec3(max(_e243, 0.000001f)));
        let _e247 = opacity;
        let _e250 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e246.x, _e246.y, _e246.z, (_e247 * _e250));
    } else {
        let _e259 = unnamed.packed_indices[0i][3u];
        let _e265 = unnamed.packed_indices[0i][3u];
        let _e270 = fog_tex_coord_1;
        let _e272 = textureSample(wired_bindless_images[(_e259 & 4095u)], wired_bindless_samplers[((_e265 >> bitcast<u32>(12i)) & 255u)], _e270.xy);
        let _e274 = unnamed.fogColor;
        fog = (_e272 * _e274);
    }
    param_10 = 0u;
    let _e276 = frag_tex_coord0_1;
    param_11 = _e276;
    param_12 = 0i;
    let _e277 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e277;
    param_13 = 1u;
    let _e278 = frag_tex_coord1_1;
    param_14 = _e278;
    param_15 = 1i;
    let _e279 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e279;
    if override_type_3_ {
        let _e280 = sampledColor1_;
        local_2 = _e280.xyz;
    } else {
        let _e282 = sampledColor0_;
        local_2 = _e282.xyz;
    }
    let _e284 = local_2;
    materialAlbedo = _e284;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e289 = sampledColor0_;
    let _e290 = frag_color;
    color0_ = (_e289 * _e290);
    if override_type_3_1 {
        let _e292 = sampledColor1_;
        color1_ = _e292;
        let _e293 = color0_;
        let _e295 = color1_;
        let _e297 = (_e293.xyz + _e295.xyz);
        let _e299 = color0_[3u];
        let _e301 = color1_[3u];
        base = vec4<f32>(_e297.x, _e297.y, _e297.z, (_e299 * _e301));
    } else {
        if override_type_3_2 {
            let _e307 = sampledColor1_;
            let _e308 = frag_color;
            color1_1 = (_e307 * _e308);
            let _e310 = color0_;
            let _e312 = color1_1;
            let _e314 = (_e310.xyz + _e312.xyz);
            let _e316 = color0_[3u];
            let _e318 = color1_1[3u];
            base = vec4<f32>(_e314.x, _e314.y, _e314.z, (_e316 * _e318));
        } else {
            let _e324 = sampledColor1_;
            let _e325 = frag_color;
            color1_2 = (_e324 * _e325);
            let _e327 = color0_;
            let _e329 = color1_2;
            let _e331 = (_e327.xyz * _e329.xyz);
            base[0u] = _e331.x;
            base[1u] = _e331.y;
            base[2u] = _e331.z;
            let _e339 = color0_[3u];
            let _e341 = color1_2[3u];
            base[3u] = (_e339 * _e341);
        }
    }
    phi_1057_ = override_type_3_3;
    if override_type_3_3 {
        let _e345 = unnamed.worldLightParams;
        phi_1057_ = any((_e345.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e350 = phi_1057_;
    if _e350 {
        let _e353 = unnamed.worldLightParams[1u];
        wetness = clamp(_e353, 0f, 1f);
        let _e357 = unnamed.worldLightParams[2u];
        frost = clamp(_e357, 0f, 1f);
        let _e359 = base;
        luminance = dot(_e359.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e362 = wetness;
        let _e364 = base;
        let _e366 = (_e364.xyz * mix(1f, 0.82f, _e362));
        base[0u] = _e366.x;
        base[1u] = _e366.y;
        base[2u] = _e366.z;
        let _e373 = base;
        let _e375 = luminance;
        let _e377 = luminance;
        let _e379 = luminance;
        let _e381 = frost;
        let _e384 = mix(_e373.xyz, vec3<f32>((_e375 * 0.88f), (_e377 * 0.94f), _e379), vec3((_e381 * 0.55f)));
        base[0u] = _e384.x;
        base[1u] = _e384.y;
        base[2u] = _e384.z;
        let _e391 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e391).z);
        let _e397 = unnamed.worldLightParams[3u];
        let _e399 = upward;
        snowCoverage = (clamp(_e397, 0f, 1f) * _e399);
        let _e401 = base;
        let _e403 = snowCoverage;
        let _e406 = mix(_e401.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e403 * 0.82f)));
        base[0u] = _e406.x;
        base[1u] = _e406.y;
        base[2u] = _e406.z;
    }
    let _e415 = unnamed.materialFactors[0u];
    if (_e415 >= 0f) {
        let _e418 = unnamed.materialBaseColor;
        let _e419 = base;
        base = (_e419 * _e418);
    }
    let _e421 = color0_;
    let _e424 = unnamed.emissionRadiance;
    let _e427 = base;
    let _e429 = (_e427.xyz + (_e421.xyz * _e424.xyz));
    base[0u] = _e429.x;
    base[1u] = _e429.y;
    base[2u] = _e429.z;
    if override_type_3_4 {
        if override_type_3_5 {
            let _e439 = unnamed.packed_indices[2i][0u];
            let _e445 = unnamed.packed_indices[2i][0u];
            let _e450 = frag_tex_coord0_1;
            let _e451 = textureSample(wired_bindless_images[(_e439 & 4095u)], wired_bindless_samplers[((_e445 >> bitcast<u32>(12i)) & 255u)], _e450);
            local_3 = _e451.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e453 = local_3;
        orm = _e453;
        let _e455 = orm[0u];
        let _e458 = unnamed.materialFactors[2u];
        ao = mix(1f, _e455, clamp(_e458, 0f, 1f));
        let _e462 = orm[1u];
        let _e465 = unnamed.materialFactors[1u];
        let _e469 = unnamed.worldLightParams[1u];
        let _e474 = unnamed.worldLightParams[2u];
        let _e479 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e462 * _e465) - (0.35f * _e469)) + (0.3f * _e474)) + (0.4f * _e479)), 0.04f, 1f);
        let _e484 = orm[2u];
        let _e487 = unnamed.materialFactors[0u];
        metalness = clamp((_e484 * _e487), 0f, 1f);
        let _e490 = ibl_N_1;
        ibl_n = normalize(_e490);
        let _e492 = ibl_V_1;
        ibl_v = normalize(_e492);
        let _e494 = materialAlbedo;
        let _e496 = unnamed.materialBaseColor;
        let _e499 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e494 * _e496.xyz), vec3(_e499));
        let _e502 = ibl_n;
        let _e503 = ibl_v;
        NdotV = max(dot(_e502, _e503), 0f);
        let _e506 = NdotV;
        param_16 = _e506;
        let _e507 = F0_1;
        param_17 = _e507;
        let _e508 = roughness_1;
        param_18 = _e508;
        let _e509 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_16), (&param_17), (&param_18));
        F_amb = _e509;
        let _e510 = ibl_v;
        let _e512 = ibl_n;
        R = reflect(-(_e510), _e512);
        let _e516 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e516, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e518 = environmentBlend;
        if (_e518 < 1f) {
            let _e520 = R;
            let _e521 = roughness_1;
            let _e522 = textureNumLevels(previousRadianceCube);
            let _e527 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e520, (_e521 * f32((i32(_e522) - 1i))));
            previousPrefiltered = _e527.xyz;
        }
        let _e529 = previousPrefiltered;
        prefiltered = _e529;
        let _e530 = environmentBlend;
        if (_e530 > 0f) {
            let _e532 = R;
            let _e533 = roughness_1;
            let _e534 = textureNumLevels(radianceCube);
            let _e539 = textureSampleLevel(radianceCube, radianceCube_sampler, _e532, (_e533 * f32((i32(_e534) - 1i))));
            currentPrefiltered = _e539.xyz;
            let _e541 = environmentBlend;
            if (_e541 == 1f) {
                let _e543 = currentPrefiltered;
                local_4 = _e543;
            } else {
                let _e544 = previousPrefiltered;
                let _e545 = currentPrefiltered;
                let _e546 = environmentBlend;
                local_4 = mix(_e544, _e545, vec3(_e546));
            }
            let _e549 = local_4;
            prefiltered = _e549;
        }
        let _e550 = NdotV;
        let _e551 = roughness_1;
        let _e553 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e550, _e551), 0f);
        envBRDF = _e553.xy;
        let _e555 = prefiltered;
        let _e556 = F_amb;
        let _e558 = envBRDF[0u];
        let _e561 = envBRDF[1u];
        let _e565 = ao;
        specularIBL = ((_e555 * ((_e556 * _e558) + vec3(_e561))) * _e565);
        let _e567 = gl_FragCoord_1;
        let _e569 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e567.xy / vec2<f32>(vec2<i32>(_e569)));
        let _e573 = gtaoUV;
        let _e574 = textureSample(gtaoMap, gtaoMap_sampler, _e573);
        gtao_vis = _e574.x;
        let _e576 = gtao_vis;
        let _e577 = specularIBL;
        specularIBL = (_e577 * _e576);
        let _e579 = specularIBL;
        let _e580 = base;
        let _e582 = (_e580.xyz + _e579);
        base[0u] = _e582.x;
        base[1u] = _e582.y;
        base[2u] = _e582.z;
    }
    let _e589 = wired_advanced_fog_enabled_u0028_();
    if _e589 {
        let _e590 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e590;
        if override_type_3_6 {
            let _e591 = fogAmount;
            let _e593 = base;
            let _e595 = (_e593.xyz * (1f - _e591));
            base[0u] = _e595.x;
            base[1u] = _e595.y;
            base[2u] = _e595.z;
        } else {
            if override_type_3_7 {
                let _e602 = fogAmount;
                let _e604 = base;
                base = (_e604 * (1f - _e602));
            } else {
                if override_type_3_8 {
                    let _e606 = fogAmount;
                    let _e609 = base[3u];
                    base[3u] = (_e609 * (1f - _e606));
                } else {
                    let _e612 = base;
                    let _e615 = unnamed.advancedFogColorDensity;
                    let _e617 = fogAmount;
                    let _e619 = mix(_e612.xyz, _e615.xyz, vec3(_e617));
                    base[0u] = _e619.x;
                    base[1u] = _e619.y;
                    base[2u] = _e619.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e626 = base;
            let _e629 = fog[3u];
            let _e631 = (_e626.xyz * (1f - _e629));
            base[0u] = _e631.x;
            base[1u] = _e631.y;
            base[2u] = _e631.z;
        } else {
            if override_type_3_10 {
                let _e638 = base;
                let _e640 = fog[3u];
                base = (_e638 * (1f - _e640));
            } else {
                if override_type_3_11 {
                    let _e644 = base[3u];
                    let _e646 = fog[3u];
                    base[3u] = (_e644 * (1f - _e646));
                } else {
                    let _e650 = base;
                    let _e651 = fog;
                    let _e653 = fog[3u];
                    base = mix(_e650, _e651, vec4(_e653));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e657 = base[3u];
        if (_e657 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e659 = base;
            let _e661 = base;
            if (dot(_e659.xyz, _e661.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e665 = base;
    out_color = _e665;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e13 = out_color;
    return _e13;
}
