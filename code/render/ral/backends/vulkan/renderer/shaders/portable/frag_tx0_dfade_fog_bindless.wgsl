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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e129 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e129 + 0.5f));
    let _e134 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e136 = fogType;
    let _e139 = fogType;
    return (((_e134 > 0.5f) && (_e136 >= 1i)) && (_e139 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e129 = wired_advanced_fog_enabled_u0028_();
    if !(_e129) {
        return 0f;
    }
    let _e132 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e132, 0.000001f));
    let _e137 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e137 + 0.5f));
    let _e140 = fogType_1;
    if (_e140 == 1i) {
        let _e144 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e144 <= 0f) {
            return 0f;
        }
        let _e146 = viewDepth;
        let _e149 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e146 / _e149), 0f, 1f);
    }
    let _e154 = unnamed.advancedFogColorDensity[3u];
    let _e156 = viewDepth;
    opticalDepth = (max(_e154, 0f) * _e156);
    let _e158 = fogType_1;
    if (_e158 == 2i) {
        let _e160 = opticalDepth;
        return clamp((1f - exp(-(_e160))), 0f, 1f);
    }
    let _e165 = opticalDepth;
    let _e166 = opticalDepth;
    return clamp((1f - exp(-((_e165 * _e166)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e129 = (*rgb);
    let _e132 = unnamed.worldLightParams[0u];
    boosted = (_e129 * _e132);
    let _e135 = boosted[0u];
    let _e137 = boosted[1u];
    let _e139 = boosted[2u];
    peak = max(_e135, max(_e137, _e139));
    let _e142 = peak;
    if (_e142 > 1f) {
        let _e144 = peak;
        let _e145 = boosted;
        boosted = (_e145 / vec3(_e144));
    }
    let _e148 = boosted;
    return _e148;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e130 = (*c);
    (*c) = max(_e130, vec3<f32>(0f, 0f, 0f));
    let _e132 = (*c);
    cutoff = (_e132 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e134 = (*c);
    lo = (_e134 / vec3(12.92f));
    let _e137 = (*c);
    hi = pow(((_e137 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e142 = hi;
    let _e143 = lo;
    let _e144 = cutoff;
    return mix(_e142, _e143, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e144));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e132 = (*role);
    let _e134 = (*role);
    let _e139 = unnamed.packed_indices[(_e132 / 4u)][(_e134 % 4u)];
    let _e142 = (*role);
    let _e144 = (*role);
    let _e149 = unnamed.packed_indices[(_e142 / 4u)][(_e144 % 4u)];
    let _e154 = (*uv);
    let _e155 = textureSample(wired_bindless_images[(_e139 & 4095u)], wired_bindless_samplers[((_e149 >> bitcast<u32>(12i)) & 255u)], _e154);
    c_1 = _e155;
    let _e156 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e156))) == 0i) {
        let _e161 = c_1;
        param = _e161.xyz;
        let _e163 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e163.x;
        c_1[1u] = _e163.y;
        c_1[2u] = _e163.z;
    }
    let _e170 = (*slot);
    if (lightmap_slot == (_e170 + 1i)) {
        let _e173 = c_1;
        param_1 = _e173.xyz;
        let _e175 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e175.x;
        c_1[1u] = _e175.y;
        c_1[2u] = _e175.z;
    }
    let _e182 = c_1;
    return _e182;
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

    let _e194 = (*lower);
    lo_1 = _e194.xyz;
    let _e196 = (*upper);
    hi_1 = _e196.xyz;
    let _e198 = (*ray);
    let _e201 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e198)) / max(abs(_e201), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e205 = lo_1;
    let _e206 = (*eye);
    let _e208 = inv;
    a = ((_e205 - _e206) * _e208);
    let _e210 = hi_1;
    let _e211 = (*eye);
    let _e213 = inv;
    b = ((_e210 - _e211) * _e213);
    let _e215 = a;
    let _e216 = b;
    nearT = min(_e215, _e216);
    let _e218 = a;
    let _e219 = b;
    farT = max(_e218, _e219);
    let _e222 = nearT[0u];
    let _e224 = nearT[1u];
    let _e226 = nearT[2u];
    enter = max(0f, max(_e222, max(_e224, _e226)));
    let _e231 = farT[0u];
    let _e233 = farT[1u];
    let _e235 = farT[2u];
    leave = min(1f, min(_e231, min(_e233, _e235)));
    let _e239 = leave;
    let _e240 = enter;
    if (_e239 <= _e240) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e243 = (*lower)[3u];
    let _e245 = scale;
    p = floor((vec4(_e243) / _e245));
    let _e249 = (*upper)[3u];
    let _e251 = scale;
    q = floor((vec4(_e249) / _e251));
    let _e254 = p;
    let _e255 = p;
    p = ((_e254 - (floor((_e255 / vec4(64f))) * 64f)) / vec4(63f));
    let _e263 = q;
    let _e264 = q;
    q = ((_e263 - (floor((_e264 / vec4(64f))) * 64f)) / vec4(63f));
    let _e272 = hi_1;
    let _e273 = lo_1;
    extent = ((_e272 - _e273) + vec3<f32>(0f, 0f, 128f));
    let _e276 = lo_1;
    let _e277 = p;
    let _e279 = extent;
    lightA = (_e276 + (_e277.xyz * _e279));
    let _e282 = lo_1;
    let _e283 = q;
    let _e285 = extent;
    lightB = (_e282 + (_e283.xyz * _e285));
    let _e289 = hi_1[2u];
    let _e291 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e289 - _e291) * 0.4f)));
    let _e296 = (*ray);
    distanceToSurface = max(length(_e296), 0.0001f);
    let _e299 = (*ray);
    let _e300 = distanceToSurface;
    direction = (_e299 / vec3(_e300));
    let _e303 = leave;
    let _e304 = enter;
    strideT = ((_e303 - _e304) * 0.25f);
    let _e307 = distanceToSurface;
    let _e308 = strideT;
    let _e310 = (*extinction);
    stepStops = ((_e307 * _e308) * _e310);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e312 = lo_1;
    let _e313 = (*lamp);
    let _e316 = (*lamp)[3u];
    gridLo = max(_e312, (_e313.xyz - vec3(_e316)));
    let _e320 = hi_1;
    let _e321 = (*lamp);
    let _e324 = (*lamp)[3u];
    gridHi = min(_e320, (_e321.xyz + vec3(_e324)));
    let _e328 = gridHi;
    let _e329 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e328 - _e329), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e333 = i;
        if (_e333 < 4i) {
            let _e335 = (*eye);
            let _e336 = (*ray);
            let _e337 = enter;
            let _e338 = i;
            let _e341 = strideT;
            pos = (_e335 + (_e336 * (_e337 + ((f32(_e338) + 0.5f) * _e341))));
            let _e347 = hi_1[2u];
            let _e349 = pos[2u];
            height = max((_e347 - _e349), 0f);
            let _e352 = pos;
            fold = sin(dot(_e352, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e355 = fold;
            let _e356 = pos;
            let _e358 = fold;
            strata = (_e355 * sin((dot(_e356, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e358)));
            let _e362 = height;
            let _e363 = strata;
            layer = max(0f, (_e362 * (1f + (0.32f * _e363))));
            let _e368 = edge;
            let _e369 = layer;
            let _e371 = height;
            let _e377 = strata;
            density = ((smoothstep(0f, _e368, _e369) * (0.78f + (0.42f * min((_e371 / 64f), 1f)))) * (1f + (0.22f * _e377)));
            let _e381 = transmission;
            let _e382 = stepStops;
            let _e384 = density;
            nextT = (_e381 * exp2((-(_e382) * _e384)));
            let _e388 = lightA;
            let _e389 = pos;
            da = (_e388 - _e389);
            let _e391 = lightB;
            let _e392 = pos;
            db = (_e391 - _e392);
            let _e394 = da;
            let _e395 = da;
            fallA = (16384f / (16384f + dot(_e394, _e395)));
            let _e399 = db;
            let _e400 = db;
            fallB = (16384f / (16384f + dot(_e399, _e400)));
            let _e405 = p[3u];
            let _e406 = fallA;
            let _e408 = direction;
            let _e409 = da;
            let _e412 = fallA;
            let _e419 = q[3u];
            let _e420 = fallB;
            let _e422 = direction;
            let _e423 = db;
            let _e426 = fallB;
            direct = (((_e405 * _e406) * (1f + (((0.65f * dot(_e408, _e409)) * sqrt(_e412)) / 128f))) + ((_e419 * _e420) * (1f + (((0.65f * dot(_e422, _e423)) * sqrt(_e426)) / 128f))));
            let _e434 = p[3u];
            let _e436 = q[3u];
            let _e440 = direct;
            source = ((1f - (0.12f * max(_e434, _e436))) + (1.1f * _e440));
            let _e443 = transmission;
            let _e444 = nextT;
            let _e446 = source;
            let _e448 = scatter;
            scatter = (_e448 + ((_e443 - _e444) * _e446));
            let _e450 = (*lamp);
            let _e452 = pos;
            toLamp = (_e450.xyz - _e452);
            let _e454 = toLamp;
            let _e455 = toLamp;
            d2_ = dot(_e454, _e455);
            let _e458 = (*lamp)[3u];
            let _e459 = (_e458 > 0f);
            phi_648_ = _e459;
            if _e459 {
                let _e460 = d2_;
                let _e462 = (*lamp)[3u];
                let _e464 = (*lamp)[3u];
                phi_648_ = (_e460 < (_e462 * _e464));
            }
            let _e468 = phi_648_;
            if _e468 {
                let _e469 = pos;
                let _e470 = gridLo;
                let _e472 = gridScale;
                uv_1 = clamp((((_e469 - _e470) * _e472) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e476 = uv_1;
                cell = min(floor(_e476), vec3<f32>(6f, 6f, 1f));
                let _e479 = uv_1;
                let _e480 = cell;
                w = (_e479 - _e480);
                let _e483 = cell[0u];
                x = i32(_e483);
                let _e485 = x;
                if (_e485 < 4i) {
                    let _e487 = x;
                    let _e490 = (*maskA)[(_e487 & 3i)];
                    local = _e490;
                } else {
                    let _e491 = x;
                    let _e494 = (*maskB)[(_e491 & 3i)];
                    local = _e494;
                }
                let _e495 = local;
                a0_ = _e495;
                let _e496 = x;
                if (_e496 < 3i) {
                    let _e498 = x;
                    let _e502 = (*maskA)[((_e498 + 1i) & 3i)];
                    local_1 = _e502;
                } else {
                    let _e503 = x;
                    let _e507 = (*maskB)[((_e503 + 1i) & 3i)];
                    local_1 = _e507;
                }
                let _e508 = local_1;
                a1_ = _e508;
                let _e509 = a0_;
                let _e510 = a1_;
                let _e511 = a0_;
                let _e512 = a1_;
                let _e515 = cell[1u];
                let _e518 = cell[2u];
                packedBits = ((vec4<f32>(_e509, _e510, _e511, _e512) * exp2((-(_e515) - (8f * _e518)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e524 = packedBits;
                bits = floor(_e524);
                let _e526 = bits;
                shifted = floor((_e526 * 0.5f));
                let _e529 = bits;
                let _e530 = shifted;
                let _e533 = shifted;
                let _e534 = shifted;
                let _e540 = w[1u];
                vis = mix((_e529 - (_e530 * 2f)), (_e533 - (floor((_e534 * 0.5f)) * 2f)), vec4(_e540));
                let _e543 = vis;
                let _e545 = vis;
                let _e548 = w[0u];
                slices = mix(_e543.xz, _e545.yw, vec2(_e548));
                let _e552 = slices[0u];
                let _e554 = slices[1u];
                let _e556 = w[2u];
                visibility = mix(_e552, _e554, _e556);
                let _e558 = d2_;
                let _e560 = (*lamp)[3u];
                let _e562 = (*lamp)[3u];
                radial = (1f - (_e558 / (_e560 * _e562)));
                let _e566 = direction;
                let _e567 = toLamp;
                let _e569 = d2_;
                mu = (dot(_e566, _e567) / sqrt((_e569 + 64f)));
                let _e573 = mu;
                denom = (1.2025f - (0.9f * _e573));
                let _e576 = denom;
                let _e577 = denom;
                phase = (0.7975f / (_e576 * sqrt(_e577)));
                let _e581 = transmission;
                let _e582 = nextT;
                let _e584 = visibility;
                let _e586 = radial;
                let _e588 = radial;
                let _e590 = phase;
                let _e592 = shaft;
                shaft = (_e592 + (((((_e581 - _e582) * _e584) * _e586) * _e588) * _e590));
            }
            let _e594 = nextT;
            transmission = _e594;
            continue;
        } else {
            break;
        }
        continuing {
            let _e595 = i;
            i = (_e595 + 1i);
        }
    }
    let _e597 = transmission;
    let _e598 = scatter;
    let _e599 = shaft;
    return vec3<f32>(_e597, _e598, _e599);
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
    var phi_981_: bool;

    let _e156 = unnamed.fogEyeT[3u];
    if (_e156 > 0f) {
        let _e158 = fog_tex_coord_1;
        let _e160 = unnamed.fogEyeT;
        let _e164 = unnamed.fogEyeT;
        param_2 = _e164.xyz;
        param_3 = (_e158 - _e160.xyz);
        let _e167 = unnamed.fogDistanceVector;
        param_4 = _e167;
        let _e169 = unnamed.fogDepthVector;
        param_5 = _e169;
        let _e172 = unnamed.fogEyeT[3u];
        param_6 = _e172;
        let _e174 = unnamed.fogLamp;
        param_7 = _e174;
        let _e176 = unnamed.fogMaskA;
        param_8 = _e176;
        let _e178 = unnamed.fogMaskB;
        param_9 = _e178;
        let _e179 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e179;
        let _e181 = transfer[0u];
        opacity = (1f - _e181);
        let _e184 = unnamed.fogColor;
        let _e187 = transfer[1u];
        let _e190 = unnamed.fogRgb;
        let _e193 = transfer[2u];
        let _e196 = opacity;
        let _e199 = (((_e184.xyz * _e187) + (_e190.xyz * _e193)) / vec3(max(_e196, 0.000001f)));
        let _e200 = opacity;
        let _e203 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e199.x, _e199.y, _e199.z, (_e200 * _e203));
    } else {
        let _e212 = unnamed.packed_indices[0i][3u];
        let _e218 = unnamed.packed_indices[0i][3u];
        let _e223 = fog_tex_coord_1;
        let _e225 = textureSample(wired_bindless_images[(_e212 & 4095u)], wired_bindless_samplers[((_e218 >> bitcast<u32>(12i)) & 255u)], _e223.xy);
        let _e227 = unnamed.fogColor;
        fog = (_e225 * _e227);
    }
    let _e229 = frag_color0In_1;
    param_10 = _e229.xyz;
    let _e231 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e233 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e231.x, _e231.y, _e231.z, _e233);
    param_11 = 0u;
    let _e238 = frag_tex_coord0_1;
    param_12 = _e238;
    param_13 = 0i;
    let _e239 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e239;
    let _e240 = sampledColor0_;
    let _e241 = frag_color0_;
    color0_ = (_e240 * _e241);
    let _e243 = color0_;
    base = _e243;
    if override_type_3_ {
        let _e245 = color0_[3u];
        if (_e245 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e248 = color0_[3u];
            if (_e248 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e251 = color0_[3u];
                if (_e251 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e253 = color0_;
    base = _e253;
    phi_981_ = override_type_3_3;
    if override_type_3_3 {
        let _e255 = unnamed.worldLightParams;
        phi_981_ = any((_e255.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e260 = phi_981_;
    if _e260 {
        let _e263 = unnamed.worldLightParams[1u];
        wetness = clamp(_e263, 0f, 1f);
        let _e267 = unnamed.worldLightParams[2u];
        frost = clamp(_e267, 0f, 1f);
        let _e269 = base;
        luminance = dot(_e269.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e272 = wetness;
        let _e274 = base;
        let _e276 = (_e274.xyz * mix(1f, 0.82f, _e272));
        base[0u] = _e276.x;
        base[1u] = _e276.y;
        base[2u] = _e276.z;
        let _e283 = base;
        let _e285 = luminance;
        let _e287 = luminance;
        let _e289 = luminance;
        let _e291 = frost;
        let _e294 = mix(_e283.xyz, vec3<f32>((_e285 * 0.88f), (_e287 * 0.94f), _e289), vec3((_e291 * 0.55f)));
        base[0u] = _e294.x;
        base[1u] = _e294.y;
        base[2u] = _e294.z;
    }
    let _e303 = unnamed.materialFactors[0u];
    if (_e303 >= 0f) {
        let _e306 = unnamed.materialBaseColor;
        let _e307 = base;
        base = (_e307 * _e306);
    }
    let _e309 = color0_;
    let _e312 = unnamed.emissionRadiance;
    let _e315 = base;
    let _e317 = (_e315.xyz + (_e309.xyz * _e312.xyz));
    base[0u] = _e317.x;
    base[1u] = _e317.y;
    base[2u] = _e317.z;
    let _e324 = wired_advanced_fog_enabled_u0028_();
    if _e324 {
        let _e325 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e325;
        if override_type_3_4 {
            let _e326 = fogAmount;
            let _e328 = base;
            let _e330 = (_e328.xyz * (1f - _e326));
            base[0u] = _e330.x;
            base[1u] = _e330.y;
            base[2u] = _e330.z;
        } else {
            if override_type_3_5 {
                let _e337 = fogAmount;
                let _e339 = base;
                base = (_e339 * (1f - _e337));
            } else {
                if override_type_3_6 {
                    let _e341 = fogAmount;
                    let _e344 = base[3u];
                    base[3u] = (_e344 * (1f - _e341));
                } else {
                    let _e347 = base;
                    let _e350 = unnamed.advancedFogColorDensity;
                    let _e352 = fogAmount;
                    let _e354 = mix(_e347.xyz, _e350.xyz, vec3(_e352));
                    base[0u] = _e354.x;
                    base[1u] = _e354.y;
                    base[2u] = _e354.z;
                }
            }
        }
    } else {
        if override_type_3_7 {
            let _e361 = base;
            let _e364 = fog[3u];
            let _e366 = (_e361.xyz * (1f - _e364));
            base[0u] = _e366.x;
            base[1u] = _e366.y;
            base[2u] = _e366.z;
        } else {
            if override_type_3_8 {
                let _e373 = base;
                let _e375 = fog[3u];
                base = (_e373 * (1f - _e375));
            } else {
                if override_type_3_9 {
                    let _e379 = base[3u];
                    let _e381 = fog[3u];
                    base[3u] = (_e379 * (1f - _e381));
                } else {
                    let _e385 = base;
                    let _e386 = fog;
                    let _e388 = fog[3u];
                    base = mix(_e385, _e386, vec4(_e388));
                }
            }
        }
    }
    if override_type_3_10 {
        let _e392 = base[3u];
        if (_e392 == 0f) {
            discard;
        }
    } else {
        if override_type_3_11 {
            let _e394 = base;
            let _e396 = base;
            if (dot(_e394.xyz, _e396.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e400 = gl_FragCoord_1;
    let _e405 = unnamed.packed_indices[1i][0u];
    let _e411 = unnamed.packed_indices[1i][0u];
    let _e416 = textureDimensions(wired_bindless_images[(_e405 & 4095u)], 0i);
    screenUV = (_e400.xy / vec2<f32>(vec2<i32>(_e416)));
    let _e423 = unnamed.packed_indices[1i][0u];
    let _e429 = unnamed.packed_indices[1i][0u];
    let _e434 = screenUV;
    let _e435 = textureSample(wired_bindless_images[(_e423 & 4095u)], wired_bindless_samplers[((_e429 >> bitcast<u32>(12i)) & 255u)], _e434);
    sceneDepth = _e435.x;
    let _e438 = gl_FragCoord_1[2u];
    fragDepth = _e438;
    let _e439 = fragDepth;
    let _e440 = sceneDepth;
    depthDiff = (_e439 - _e440);
    let _e443 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e443);
    let _e445 = fadeFactor;
    let _e447 = base[3u];
    base[3u] = (_e447 * _e445);
    let _e450 = fadeFactor;
    let _e451 = base;
    let _e453 = (_e451.xyz * _e450);
    base[0u] = _e453.x;
    base[1u] = _e453.y;
    base[2u] = _e453.z;
    let _e460 = base;
    out_color = _e460;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e9 = out_color;
    return _e9;
}
