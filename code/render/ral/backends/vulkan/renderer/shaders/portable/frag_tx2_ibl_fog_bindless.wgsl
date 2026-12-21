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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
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
    var materialAlbedo: vec3<f32>;
    var local_2: vec3<f32>;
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
    var param_20: f32;
    var param_21: vec3<f32>;
    var param_22: f32;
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
    var phi_1093_: bool;

    let _e211 = unnamed.fogEyeT[3u];
    if (_e211 > 0f) {
        let _e213 = fog_tex_coord_1;
        let _e215 = unnamed.fogEyeT;
        let _e219 = unnamed.fogEyeT;
        param_2 = _e219.xyz;
        param_3 = (_e213 - _e215.xyz);
        let _e222 = unnamed.fogDistanceVector;
        param_4 = _e222;
        let _e224 = unnamed.fogDepthVector;
        param_5 = _e224;
        let _e227 = unnamed.fogEyeT[3u];
        param_6 = _e227;
        let _e229 = unnamed.fogLamp;
        param_7 = _e229;
        let _e231 = unnamed.fogMaskA;
        param_8 = _e231;
        let _e233 = unnamed.fogMaskB;
        param_9 = _e233;
        let _e234 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e234;
        let _e236 = transfer[0u];
        opacity = (1f - _e236);
        let _e239 = unnamed.fogColor;
        let _e242 = transfer[1u];
        let _e245 = unnamed.fogRgb;
        let _e248 = transfer[2u];
        let _e251 = opacity;
        let _e254 = (((_e239.xyz * _e242) + (_e245.xyz * _e248)) / vec3(max(_e251, 0.000001f)));
        let _e255 = opacity;
        let _e258 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e254.x, _e254.y, _e254.z, (_e255 * _e258));
    } else {
        let _e267 = unnamed.packed_indices[0i][3u];
        let _e273 = unnamed.packed_indices[0i][3u];
        let _e278 = fog_tex_coord_1;
        let _e280 = textureSample(wired_bindless_images[(_e267 & 4095u)], wired_bindless_samplers[((_e273 >> bitcast<u32>(12i)) & 255u)], _e278.xy);
        let _e282 = unnamed.fogColor;
        fog = (_e280 * _e282);
    }
    let _e284 = frag_color0In_1;
    param_10 = _e284.xyz;
    let _e286 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e288 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e286.x, _e286.y, _e286.z, _e288);
    param_11 = 0u;
    let _e293 = frag_tex_coord0_1;
    param_12 = _e293;
    param_13 = 0i;
    let _e294 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e294;
    param_14 = 1u;
    let _e295 = frag_tex_coord1_1;
    param_15 = _e295;
    param_16 = 1i;
    let _e296 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e296;
    param_17 = 2u;
    let _e297 = frag_tex_coord2_1;
    param_18 = _e297;
    param_19 = 2i;
    let _e298 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor2_ = _e298;
    if override_type_3_ {
        let _e299 = sampledColor1_;
        local_2 = _e299.xyz;
    } else {
        let _e301 = sampledColor0_;
        local_2 = _e301.xyz;
    }
    let _e303 = local_2;
    materialAlbedo = _e303;
    let _e304 = sampledColor0_;
    let _e305 = frag_color0_;
    color0_ = (_e304 * _e305);
    if override_type_3_1 {
        let _e307 = sampledColor1_;
        color1_ = _e307;
        let _e308 = sampledColor2_;
        color2_ = _e308;
        let _e309 = color0_;
        let _e311 = color1_;
        let _e314 = color2_;
        let _e316 = ((_e309.xyz + _e311.xyz) + _e314.xyz);
        let _e318 = color0_[3u];
        let _e320 = color1_[3u];
        let _e323 = color2_[3u];
        base = vec4<f32>(_e316.x, _e316.y, _e316.z, ((_e318 * _e320) * _e323));
    } else {
        if override_type_3_2 {
            let _e329 = sampledColor1_;
            let _e330 = frag_color0_;
            color1_1 = (_e329 * _e330);
            let _e332 = sampledColor2_;
            let _e333 = frag_color0_;
            color2_1 = (_e332 * _e333);
            let _e335 = color0_;
            let _e337 = color1_1;
            let _e340 = color2_1;
            let _e342 = ((_e335.xyz + _e337.xyz) + _e340.xyz);
            let _e344 = color0_[3u];
            let _e346 = color1_1[3u];
            let _e349 = color2_1[3u];
            base = vec4<f32>(_e342.x, _e342.y, _e342.z, ((_e344 * _e346) * _e349));
        } else {
            let _e355 = sampledColor1_;
            color1_2 = _e355;
            let _e356 = sampledColor2_;
            color2_2 = _e356;
            let _e357 = color0_;
            let _e359 = color1_2;
            let _e362 = color2_2;
            let _e364 = ((_e357.xyz * _e359.xyz) * _e362.xyz);
            base[0u] = _e364.x;
            base[1u] = _e364.y;
            base[2u] = _e364.z;
            let _e372 = color0_[3u];
            let _e374 = color1_2[3u];
            let _e377 = color2_2[3u];
            base[3u] = ((_e372 * _e374) * _e377);
        }
    }
    phi_1093_ = override_type_3_3;
    if override_type_3_3 {
        let _e381 = unnamed.worldLightParams;
        phi_1093_ = any((_e381.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e386 = phi_1093_;
    if _e386 {
        let _e389 = unnamed.worldLightParams[1u];
        wetness = clamp(_e389, 0f, 1f);
        let _e393 = unnamed.worldLightParams[2u];
        frost = clamp(_e393, 0f, 1f);
        let _e395 = base;
        luminance = dot(_e395.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e398 = wetness;
        let _e400 = base;
        let _e402 = (_e400.xyz * mix(1f, 0.82f, _e398));
        base[0u] = _e402.x;
        base[1u] = _e402.y;
        base[2u] = _e402.z;
        let _e409 = base;
        let _e411 = luminance;
        let _e413 = luminance;
        let _e415 = luminance;
        let _e417 = frost;
        let _e420 = mix(_e409.xyz, vec3<f32>((_e411 * 0.88f), (_e413 * 0.94f), _e415), vec3((_e417 * 0.55f)));
        base[0u] = _e420.x;
        base[1u] = _e420.y;
        base[2u] = _e420.z;
        let _e427 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e427).z);
        let _e433 = unnamed.worldLightParams[3u];
        let _e435 = upward;
        snowCoverage = (clamp(_e433, 0f, 1f) * _e435);
        let _e437 = base;
        let _e439 = snowCoverage;
        let _e442 = mix(_e437.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e439 * 0.82f)));
        base[0u] = _e442.x;
        base[1u] = _e442.y;
        base[2u] = _e442.z;
    }
    let _e451 = unnamed.materialFactors[0u];
    if (_e451 >= 0f) {
        let _e454 = unnamed.materialBaseColor;
        let _e455 = base;
        base = (_e455 * _e454);
    }
    let _e457 = color0_;
    let _e460 = unnamed.emissionRadiance;
    let _e463 = base;
    let _e465 = (_e463.xyz + (_e457.xyz * _e460.xyz));
    base[0u] = _e465.x;
    base[1u] = _e465.y;
    base[2u] = _e465.z;
    if override_type_3_4 {
        if override_type_3_5 {
            let _e475 = unnamed.packed_indices[2i][0u];
            let _e481 = unnamed.packed_indices[2i][0u];
            let _e486 = frag_tex_coord0_1;
            let _e487 = textureSample(wired_bindless_images[(_e475 & 4095u)], wired_bindless_samplers[((_e481 >> bitcast<u32>(12i)) & 255u)], _e486);
            local_3 = _e487.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e489 = local_3;
        orm = _e489;
        let _e491 = orm[0u];
        let _e494 = unnamed.materialFactors[2u];
        ao = mix(1f, _e491, clamp(_e494, 0f, 1f));
        let _e498 = orm[1u];
        let _e501 = unnamed.materialFactors[1u];
        let _e505 = unnamed.worldLightParams[1u];
        let _e510 = unnamed.worldLightParams[2u];
        let _e515 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e498 * _e501) - (0.35f * _e505)) + (0.3f * _e510)) + (0.4f * _e515)), 0.04f, 1f);
        let _e520 = orm[2u];
        let _e523 = unnamed.materialFactors[0u];
        metalness = clamp((_e520 * _e523), 0f, 1f);
        let _e526 = ibl_N_1;
        ibl_n = normalize(_e526);
        let _e528 = ibl_V_1;
        ibl_v = normalize(_e528);
        let _e530 = materialAlbedo;
        let _e532 = unnamed.materialBaseColor;
        let _e535 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e530 * _e532.xyz), vec3(_e535));
        let _e538 = ibl_n;
        let _e539 = ibl_v;
        NdotV = max(dot(_e538, _e539), 0f);
        let _e542 = NdotV;
        param_20 = _e542;
        let _e543 = F0_1;
        param_21 = _e543;
        let _e544 = roughness_1;
        param_22 = _e544;
        let _e545 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_20), (&param_21), (&param_22));
        F_amb = _e545;
        let _e546 = ibl_v;
        let _e548 = ibl_n;
        R = reflect(-(_e546), _e548);
        let _e552 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e552, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e554 = environmentBlend;
        if (_e554 < 1f) {
            let _e556 = R;
            let _e557 = roughness_1;
            let _e558 = textureNumLevels(previousRadianceCube);
            let _e563 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e556, (_e557 * f32((i32(_e558) - 1i))));
            previousPrefiltered = _e563.xyz;
        }
        let _e565 = previousPrefiltered;
        prefiltered = _e565;
        let _e566 = environmentBlend;
        if (_e566 > 0f) {
            let _e568 = R;
            let _e569 = roughness_1;
            let _e570 = textureNumLevels(radianceCube);
            let _e575 = textureSampleLevel(radianceCube, radianceCube_sampler, _e568, (_e569 * f32((i32(_e570) - 1i))));
            currentPrefiltered = _e575.xyz;
            let _e577 = environmentBlend;
            if (_e577 == 1f) {
                let _e579 = currentPrefiltered;
                local_4 = _e579;
            } else {
                let _e580 = previousPrefiltered;
                let _e581 = currentPrefiltered;
                let _e582 = environmentBlend;
                local_4 = mix(_e580, _e581, vec3(_e582));
            }
            let _e585 = local_4;
            prefiltered = _e585;
        }
        let _e586 = NdotV;
        let _e587 = roughness_1;
        let _e589 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e586, _e587), 0f);
        envBRDF = _e589.xy;
        let _e591 = prefiltered;
        let _e592 = F_amb;
        let _e594 = envBRDF[0u];
        let _e597 = envBRDF[1u];
        let _e601 = ao;
        specularIBL = ((_e591 * ((_e592 * _e594) + vec3(_e597))) * _e601);
        let _e603 = gl_FragCoord_1;
        let _e605 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e603.xy / vec2<f32>(vec2<i32>(_e605)));
        let _e609 = gtaoUV;
        let _e610 = textureSample(gtaoMap, gtaoMap_sampler, _e609);
        gtao_vis = _e610.x;
        let _e612 = gtao_vis;
        let _e613 = specularIBL;
        specularIBL = (_e613 * _e612);
        let _e615 = specularIBL;
        let _e616 = base;
        let _e618 = (_e616.xyz + _e615);
        base[0u] = _e618.x;
        base[1u] = _e618.y;
        base[2u] = _e618.z;
    }
    let _e625 = wired_advanced_fog_enabled_u0028_();
    if _e625 {
        let _e626 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e626;
        if override_type_3_6 {
            let _e627 = fogAmount;
            let _e629 = base;
            let _e631 = (_e629.xyz * (1f - _e627));
            base[0u] = _e631.x;
            base[1u] = _e631.y;
            base[2u] = _e631.z;
        } else {
            if override_type_3_7 {
                let _e638 = fogAmount;
                let _e640 = base;
                base = (_e640 * (1f - _e638));
            } else {
                if override_type_3_8 {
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
        if override_type_3_9 {
            let _e662 = base;
            let _e665 = fog[3u];
            let _e667 = (_e662.xyz * (1f - _e665));
            base[0u] = _e667.x;
            base[1u] = _e667.y;
            base[2u] = _e667.z;
        } else {
            if override_type_3_10 {
                let _e674 = base;
                let _e676 = fog[3u];
                base = (_e674 * (1f - _e676));
            } else {
                if override_type_3_11 {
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
    if override_type_3_12 {
        let _e693 = base[3u];
        if (_e693 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e695 = base;
            let _e697 = base;
            if (dot(_e695.xyz, _e697.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e701 = base;
    out_color = _e701;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e17 = out_color;
    return _e17;
}
