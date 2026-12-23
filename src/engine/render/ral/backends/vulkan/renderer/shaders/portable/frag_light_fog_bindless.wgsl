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
    _pad_to_packed_indices: array<vec4<f32>, 26>,
    packed_indices: array<vec4<u32>, 3>,
    _pad_worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(3) override alpha_to_coverage: i32 = 0i;
override override_type_6_: bool = (alpha_to_coverage != 0i);
@id(0) override alpha_test_func: i32 = 0i;
override override_type_6_1: bool = (alpha_test_func == 1i);
override override_type_6_2: bool = (alpha_test_func == 2i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_6_3: bool = (alpha_test_func == 3i);
override override_type_6_4: bool = (alpha_test_func == 1i);
override override_type_6_5: bool = (alpha_test_func == 2i);
override override_type_6_6: bool = (alpha_test_func == 3i);
@id(5) override abs_light: i32 = 0i;
override override_type_6_7: bool = (abs_light != 0i);

@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> L_1: vec4<f32>;
var<private> V_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e109 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e109 + 0.5f));
    let _e114 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e116 = fogType;
    let _e119 = fogType;
    return (((_e114 > 0.5f) && (_e116 >= 1i)) && (_e119 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e109 = wired_advanced_fog_enabled_u0028_();
    if !(_e109) {
        return 0f;
    }
    let _e112 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e112, 0.000001f));
    let _e117 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e117 + 0.5f));
    let _e120 = fogType_1;
    if (_e120 == 1i) {
        let _e124 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e124 <= 0f) {
            return 0f;
        }
        let _e126 = viewDepth;
        let _e129 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e126 / _e129), 0f, 1f);
    }
    let _e134 = unnamed.advancedFogColorDensity[3u];
    let _e136 = viewDepth;
    opticalDepth = (max(_e134, 0f) * _e136);
    let _e138 = fogType_1;
    if (_e138 == 2i) {
        let _e140 = opticalDepth;
        return clamp((1f - exp(-(_e140))), 0f, 1f);
    }
    let _e145 = opticalDepth;
    let _e146 = opticalDepth;
    return clamp((1f - exp(-((_e145 * _e146)))), 0f, 1f);
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e118 = unnamed.packed_indices[0i][0u];
    let _e124 = unnamed.packed_indices[0i][0u];
    let _e129 = textureDimensions(wired_bindless_images[(_e118 & 4095u)], 0i);
    ts = vec2<i32>(_e129);
    let _e132 = (*tc)[0u];
    let _e134 = ts[0u];
    let _e137 = dpdx((_e132 * f32(_e134)));
    dx = max(abs(_e137), 0.001f);
    let _e141 = (*tc)[1u];
    let _e143 = ts[1u];
    let _e146 = dpdy((_e141 * f32(_e143)));
    dy = max(abs(_e146), 0.001f);
    let _e149 = dx;
    let _e150 = dy;
    dxy = max(_e149, _e150);
    let _e152 = dxy;
    scale = max((1f / _e152), 1f);
    let _e155 = (*threshold);
    let _e156 = (*alpha);
    let _e157 = (*threshold);
    let _e159 = scale;
    ac = (_e155 + ((_e156 - _e157) * _e159));
    let _e162 = ac;
    return _e162;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e110 = (*c);
    (*c) = max(_e110, vec3<f32>(0f, 0f, 0f));
    let _e112 = (*c);
    cutoff = (_e112 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e114 = (*c);
    lo = (_e114 / vec3(12.92f));
    let _e117 = (*c);
    hi = pow(((_e117 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e122 = hi;
    let _e123 = lo;
    let _e124 = cutoff;
    return mix(_e122, _e123, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e124));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;

    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e121 = (*role);
    let _e123 = (*role);
    let _e128 = unnamed.packed_indices[(_e121 / 4u)][(_e123 % 4u)];
    let _e133 = (*uv);
    let _e134 = textureSample(wired_bindless_images[(_e118 & 4095u)], wired_bindless_samplers[((_e128 >> bitcast<u32>(12i)) & 255u)], _e133);
    c_1 = _e134;
    let _e135 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e135))) != 0i) {
        let _e140 = c_1;
        return _e140;
    }
    let _e141 = c_1;
    param = _e141.xyz;
    let _e143 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_1[0u] = _e143.x;
    c_1[1u] = _e143.y;
    c_1[2u] = _e143.z;
    let _e150 = c_1;
    return _e150;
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
    var scale_1: vec4<f32>;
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
    var phi_667_: bool;

    let _e174 = (*lower);
    lo_1 = _e174.xyz;
    let _e176 = (*upper);
    hi_1 = _e176.xyz;
    let _e178 = (*ray);
    let _e181 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e178)) / max(abs(_e181), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e185 = lo_1;
    let _e186 = (*eye);
    let _e188 = inv;
    a = ((_e185 - _e186) * _e188);
    let _e190 = hi_1;
    let _e191 = (*eye);
    let _e193 = inv;
    b = ((_e190 - _e191) * _e193);
    let _e195 = a;
    let _e196 = b;
    nearT = min(_e195, _e196);
    let _e198 = a;
    let _e199 = b;
    farT = max(_e198, _e199);
    let _e202 = nearT[0u];
    let _e204 = nearT[1u];
    let _e206 = nearT[2u];
    enter = max(0f, max(_e202, max(_e204, _e206)));
    let _e211 = farT[0u];
    let _e213 = farT[1u];
    let _e215 = farT[2u];
    leave = min(1f, min(_e211, min(_e213, _e215)));
    let _e219 = leave;
    let _e220 = enter;
    if (_e219 <= _e220) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e223 = (*lower)[3u];
    let _e225 = scale_1;
    p = floor((vec4(_e223) / _e225));
    let _e229 = (*upper)[3u];
    let _e231 = scale_1;
    q = floor((vec4(_e229) / _e231));
    let _e234 = p;
    let _e235 = p;
    p = ((_e234 - (floor((_e235 / vec4(64f))) * 64f)) / vec4(63f));
    let _e243 = q;
    let _e244 = q;
    q = ((_e243 - (floor((_e244 / vec4(64f))) * 64f)) / vec4(63f));
    let _e252 = hi_1;
    let _e253 = lo_1;
    extent = ((_e252 - _e253) + vec3<f32>(0f, 0f, 128f));
    let _e256 = lo_1;
    let _e257 = p;
    let _e259 = extent;
    lightA = (_e256 + (_e257.xyz * _e259));
    let _e262 = lo_1;
    let _e263 = q;
    let _e265 = extent;
    lightB = (_e262 + (_e263.xyz * _e265));
    let _e269 = hi_1[2u];
    let _e271 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e269 - _e271) * 0.4f)));
    let _e276 = (*ray);
    distanceToSurface = max(length(_e276), 0.0001f);
    let _e279 = (*ray);
    let _e280 = distanceToSurface;
    direction = (_e279 / vec3(_e280));
    let _e283 = leave;
    let _e284 = enter;
    strideT = ((_e283 - _e284) * 0.25f);
    let _e287 = distanceToSurface;
    let _e288 = strideT;
    let _e290 = (*extinction);
    stepStops = ((_e287 * _e288) * _e290);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e292 = lo_1;
    let _e293 = (*lamp);
    let _e296 = (*lamp)[3u];
    gridLo = max(_e292, (_e293.xyz - vec3(_e296)));
    let _e300 = hi_1;
    let _e301 = (*lamp);
    let _e304 = (*lamp)[3u];
    gridHi = min(_e300, (_e301.xyz + vec3(_e304)));
    let _e308 = gridHi;
    let _e309 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e308 - _e309), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e313 = i;
        if (_e313 < 4i) {
            let _e315 = (*eye);
            let _e316 = (*ray);
            let _e317 = enter;
            let _e318 = i;
            let _e321 = strideT;
            pos = (_e315 + (_e316 * (_e317 + ((f32(_e318) + 0.5f) * _e321))));
            let _e327 = hi_1[2u];
            let _e329 = pos[2u];
            height = max((_e327 - _e329), 0f);
            let _e332 = pos;
            fold = sin(dot(_e332, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e335 = fold;
            let _e336 = pos;
            let _e338 = fold;
            strata = (_e335 * sin((dot(_e336, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e338)));
            let _e342 = height;
            let _e343 = strata;
            layer = max(0f, (_e342 * (1f + (0.32f * _e343))));
            let _e348 = edge;
            let _e349 = layer;
            let _e351 = height;
            let _e357 = strata;
            density = ((smoothstep(0f, _e348, _e349) * (0.78f + (0.42f * min((_e351 / 64f), 1f)))) * (1f + (0.22f * _e357)));
            let _e361 = transmission;
            let _e362 = stepStops;
            let _e364 = density;
            nextT = (_e361 * exp2((-(_e362) * _e364)));
            let _e368 = lightA;
            let _e369 = pos;
            da = (_e368 - _e369);
            let _e371 = lightB;
            let _e372 = pos;
            db = (_e371 - _e372);
            let _e374 = da;
            let _e375 = da;
            fallA = (16384f / (16384f + dot(_e374, _e375)));
            let _e379 = db;
            let _e380 = db;
            fallB = (16384f / (16384f + dot(_e379, _e380)));
            let _e385 = p[3u];
            let _e386 = fallA;
            let _e388 = direction;
            let _e389 = da;
            let _e392 = fallA;
            let _e399 = q[3u];
            let _e400 = fallB;
            let _e402 = direction;
            let _e403 = db;
            let _e406 = fallB;
            direct = (((_e385 * _e386) * (1f + (((0.65f * dot(_e388, _e389)) * sqrt(_e392)) / 128f))) + ((_e399 * _e400) * (1f + (((0.65f * dot(_e402, _e403)) * sqrt(_e406)) / 128f))));
            let _e414 = p[3u];
            let _e416 = q[3u];
            let _e420 = direct;
            source = ((1f - (0.12f * max(_e414, _e416))) + (1.1f * _e420));
            let _e423 = transmission;
            let _e424 = nextT;
            let _e426 = source;
            let _e428 = scatter;
            scatter = (_e428 + ((_e423 - _e424) * _e426));
            let _e430 = (*lamp);
            let _e432 = pos;
            toLamp = (_e430.xyz - _e432);
            let _e434 = toLamp;
            let _e435 = toLamp;
            d2_ = dot(_e434, _e435);
            let _e438 = (*lamp)[3u];
            let _e439 = (_e438 > 0f);
            phi_667_ = _e439;
            if _e439 {
                let _e440 = d2_;
                let _e442 = (*lamp)[3u];
                let _e444 = (*lamp)[3u];
                phi_667_ = (_e440 < (_e442 * _e444));
            }
            let _e448 = phi_667_;
            if _e448 {
                let _e449 = pos;
                let _e450 = gridLo;
                let _e452 = gridScale;
                uv_1 = clamp((((_e449 - _e450) * _e452) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e456 = uv_1;
                cell = min(floor(_e456), vec3<f32>(6f, 6f, 1f));
                let _e459 = uv_1;
                let _e460 = cell;
                w = (_e459 - _e460);
                let _e463 = cell[0u];
                x = i32(_e463);
                let _e465 = x;
                if (_e465 < 4i) {
                    let _e467 = x;
                    let _e470 = (*maskA)[(_e467 & 3i)];
                    local = _e470;
                } else {
                    let _e471 = x;
                    let _e474 = (*maskB)[(_e471 & 3i)];
                    local = _e474;
                }
                let _e475 = local;
                a0_ = _e475;
                let _e476 = x;
                if (_e476 < 3i) {
                    let _e478 = x;
                    let _e482 = (*maskA)[((_e478 + 1i) & 3i)];
                    local_1 = _e482;
                } else {
                    let _e483 = x;
                    let _e487 = (*maskB)[((_e483 + 1i) & 3i)];
                    local_1 = _e487;
                }
                let _e488 = local_1;
                a1_ = _e488;
                let _e489 = a0_;
                let _e490 = a1_;
                let _e491 = a0_;
                let _e492 = a1_;
                let _e495 = cell[1u];
                let _e498 = cell[2u];
                packedBits = ((vec4<f32>(_e489, _e490, _e491, _e492) * exp2((-(_e495) - (8f * _e498)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e504 = packedBits;
                bits = floor(_e504);
                let _e506 = bits;
                shifted = floor((_e506 * 0.5f));
                let _e509 = bits;
                let _e510 = shifted;
                let _e513 = shifted;
                let _e514 = shifted;
                let _e520 = w[1u];
                vis = mix((_e509 - (_e510 * 2f)), (_e513 - (floor((_e514 * 0.5f)) * 2f)), vec4(_e520));
                let _e523 = vis;
                let _e525 = vis;
                let _e528 = w[0u];
                slices = mix(_e523.xz, _e525.yw, vec2(_e528));
                let _e532 = slices[0u];
                let _e534 = slices[1u];
                let _e536 = w[2u];
                visibility = mix(_e532, _e534, _e536);
                let _e538 = d2_;
                let _e540 = (*lamp)[3u];
                let _e542 = (*lamp)[3u];
                radial = (1f - (_e538 / (_e540 * _e542)));
                let _e546 = direction;
                let _e547 = toLamp;
                let _e549 = d2_;
                mu = (dot(_e546, _e547) / sqrt((_e549 + 64f)));
                let _e553 = mu;
                denom = (1.2025f - (0.9f * _e553));
                let _e556 = denom;
                let _e557 = denom;
                phase = (0.7975f / (_e556 * sqrt(_e557)));
                let _e561 = transmission;
                let _e562 = nextT;
                let _e564 = visibility;
                let _e566 = radial;
                let _e568 = radial;
                let _e570 = phase;
                let _e572 = shaft;
                shaft = (_e572 + (((((_e561 - _e562) * _e564) * _e566) * _e568) * _e570));
            }
            let _e574 = nextT;
            transmission = _e574;
            continue;
        } else {
            break;
        }
        continuing {
            let _e575 = i;
            i = (_e575 + 1i);
        }
    }
    let _e577 = transmission;
    let _e578 = scatter;
    let _e579 = shaft;
    return vec3<f32>(_e577, _e578, _e579);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_1: vec3<f32>;
    var param_2: vec3<f32>;
    var param_3: vec4<f32>;
    var param_4: vec4<f32>;
    var param_5: f32;
    var param_6: vec4<f32>;
    var param_7: vec4<f32>;
    var param_8: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var parallax_tc: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var param_11: i32;
    var param_12: f32;
    var param_13: f32;
    var param_14: vec2<f32>;
    var param_15: f32;
    var param_16: f32;
    var param_17: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var intens: vec3<f32>;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;

    let _e140 = unnamed.fogEyeT[3u];
    if (_e140 > 0f) {
        let _e142 = fog_tex_coord_1;
        let _e144 = unnamed.fogEyeT;
        let _e148 = unnamed.fogEyeT;
        param_1 = _e148.xyz;
        param_2 = (_e142 - _e144.xyz);
        let _e151 = unnamed.fogDistanceVector;
        param_3 = _e151;
        let _e153 = unnamed.fogDepthVector;
        param_4 = _e153;
        let _e156 = unnamed.fogEyeT[3u];
        param_5 = _e156;
        param_6 = vec4<f32>(0f, 0f, 0f, 0f);
        param_7 = vec4<f32>(0f, 0f, 0f, 0f);
        param_8 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e157 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_1), (&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        transfer = _e157;
        let _e159 = transfer[0u];
        opacity = (1f - _e159);
        let _e162 = transfer[1u];
        let _e163 = opacity;
        let _e166 = vec3((_e162 / max(_e163, 0.000001f)));
        let _e167 = opacity;
        fog = vec4<f32>(_e166.x, _e166.y, _e166.z, _e167);
    } else {
        let _e175 = unnamed.packed_indices[0i][1u];
        let _e181 = unnamed.packed_indices[0i][1u];
        let _e186 = fog_tex_coord_1;
        let _e188 = textureSample(wired_bindless_images[(_e175 & 4095u)], wired_bindless_samplers[((_e181 >> bitcast<u32>(12i)) & 255u)], _e186.xy);
        fog = _e188;
    }
    let _e189 = frag_tex_coord_1;
    parallax_tc = _e189;
    let _e190 = N_1;
    Np = _e190;
    param_9 = 0u;
    let _e191 = parallax_tc;
    param_10 = _e191;
    param_11 = 0i;
    let _e192 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    base = _e192;
    if override_type_6_ {
        if override_type_6_1 {
            let _e194 = base[3u];
            base[3u] = select(0f, 1f, (_e194 > 0f));
        } else {
            if override_type_6_2 {
                let _e199 = base[3u];
                param_12 = alpha_test_value;
                param_13 = (1f - _e199);
                let _e201 = frag_tex_coord_1;
                param_14 = _e201;
                let _e202 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_12), (&param_13), (&param_14));
                base[3u] = _e202;
            } else {
                if override_type_6_3 {
                    param_15 = alpha_test_value;
                    let _e205 = base[3u];
                    param_16 = _e205;
                    let _e206 = frag_tex_coord_1;
                    param_17 = _e206;
                    let _e207 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_15), (&param_16), (&param_17));
                    base[3u] = _e207;
                }
            }
        }
    } else {
        if override_type_6_4 {
            let _e210 = base[3u];
            if (_e210 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e213 = base[3u];
                if (_e213 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_6_6 {
                    let _e216 = base[3u];
                    if (_e216 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e219 = unnamed.lightColor;
    lightColorRadius = _e219;
    let _e220 = L_1;
    nL = normalize(_e220.xyz);
    let _e223 = V_1;
    nV = normalize(_e223.xyz);
    let _e226 = L_1;
    let _e228 = L_1;
    let _e232 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e226.xyz, _e228.xyz) * _e232));
    let _e235 = intensFactor;
    if (_e235 <= 0f) {
        discard;
    }
    let _e237 = lightColorRadius;
    let _e239 = intensFactor;
    intens = (_e237.xyz * _e239);
    let _e241 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e241;
    let _e242 = wired_advanced_fog_enabled_u0028_();
    if !(_e242) {
        let _e245 = fog[3u];
        fogAmount = _e245;
    }
    let _e246 = fogAmount;
    let _e248 = base;
    let _e250 = (_e248.xyz * (1f - _e246));
    base[0u] = _e250.x;
    base[1u] = _e250.y;
    base[2u] = _e250.z;
    let _e257 = Np;
    let _e258 = nL;
    diffuse = dot(_e257, _e258);
    let _e260 = Np;
    let _e261 = nL;
    let _e262 = nV;
    specFactor = dot(_e260, normalize((_e261 + _e262)));
    if override_type_6_7 {
        let _e266 = diffuse;
        let _e267 = Np;
        let _e268 = nV;
        if ((_e266 * dot(_e267, _e268)) <= 0f) {
            discard;
        }
        let _e272 = diffuse;
        diffuse = abs(_e272);
        let _e274 = specFactor;
        specFactor = abs(_e274);
    } else {
        let _e276 = diffuse;
        diffuse = max(_e276, 0f);
        let _e278 = specFactor;
        specFactor = max(_e278, 0f);
    }
    let _e280 = specFactor;
    let _e284 = base;
    spec = ((vec4((pow(_e280, 10f) * 0.25f)) * _e284) * 0.8f);
    let _e287 = base;
    let _e288 = diffuse;
    let _e291 = spec;
    let _e293 = intens;
    out_color = (((_e287 * vec4(_e288)) + _e291) * vec4<f32>(_e293.x, _e293.y, _e293.z, 1f));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(2) L: vec4<f32>, @location(3) V: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    L_1 = L;
    V_1 = V;
    main_1();
    let _e13 = out_color;
    return _e13;
}
