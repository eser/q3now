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

    let _e130 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e130 + 0.5f));
    let _e135 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e137 = fogType;
    let _e140 = fogType;
    return (((_e135 > 0.5f) && (_e137 >= 1i)) && (_e140 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e130 = wired_advanced_fog_enabled_u0028_();
    if !(_e130) {
        return 0f;
    }
    let _e133 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e133, 0.000001f));
    let _e138 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e138 + 0.5f));
    let _e141 = fogType_1;
    if (_e141 == 1i) {
        let _e145 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e145 <= 0f) {
            return 0f;
        }
        let _e147 = viewDepth;
        let _e150 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e147 / _e150), 0f, 1f);
    }
    let _e155 = unnamed.advancedFogColorDensity[3u];
    let _e157 = viewDepth;
    opticalDepth = (max(_e155, 0f) * _e157);
    let _e159 = fogType_1;
    if (_e159 == 2i) {
        let _e161 = opticalDepth;
        return clamp((1f - exp(-(_e161))), 0f, 1f);
    }
    let _e166 = opticalDepth;
    let _e167 = opticalDepth;
    return clamp((1f - exp(-((_e166 * _e167)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e130 = (*rgb);
    let _e133 = unnamed.worldLightParams[0u];
    boosted = (_e130 * _e133);
    let _e136 = boosted[0u];
    let _e138 = boosted[1u];
    let _e140 = boosted[2u];
    peak = max(_e136, max(_e138, _e140));
    let _e143 = peak;
    if (_e143 > 1f) {
        let _e145 = peak;
        let _e146 = boosted;
        boosted = (_e146 / vec3(_e145));
    }
    let _e149 = boosted;
    return _e149;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e131 = (*c);
    (*c) = max(_e131, vec3<f32>(0f, 0f, 0f));
    let _e133 = (*c);
    cutoff = (_e133 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e135 = (*c);
    lo = (_e135 / vec3(12.92f));
    let _e138 = (*c);
    hi = pow(((_e138 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e143 = hi;
    let _e144 = lo;
    let _e145 = cutoff;
    return mix(_e143, _e144, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e145));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e133 = (*role);
    let _e135 = (*role);
    let _e140 = unnamed.packed_indices[(_e133 / 4u)][(_e135 % 4u)];
    let _e143 = (*role);
    let _e145 = (*role);
    let _e150 = unnamed.packed_indices[(_e143 / 4u)][(_e145 % 4u)];
    let _e155 = (*uv);
    let _e156 = textureSample(wired_bindless_images[(_e140 & 4095u)], wired_bindless_samplers[((_e150 >> bitcast<u32>(12i)) & 255u)], _e155);
    c_1 = _e156;
    let _e157 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e157))) == 0i) {
        let _e162 = c_1;
        param = _e162.xyz;
        let _e164 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e164.x;
        c_1[1u] = _e164.y;
        c_1[2u] = _e164.z;
    }
    let _e171 = (*slot);
    if (lightmap_slot == (_e171 + 1i)) {
        let _e174 = c_1;
        param_1 = _e174.xyz;
        let _e176 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e176.x;
        c_1[1u] = _e176.y;
        c_1[2u] = _e176.z;
    }
    let _e183 = c_1;
    return _e183;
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

    let _e195 = (*lower);
    lo_1 = _e195.xyz;
    let _e197 = (*upper);
    hi_1 = _e197.xyz;
    let _e199 = (*ray);
    let _e202 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e199)) / max(abs(_e202), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e206 = lo_1;
    let _e207 = (*eye);
    let _e209 = inv;
    a = ((_e206 - _e207) * _e209);
    let _e211 = hi_1;
    let _e212 = (*eye);
    let _e214 = inv;
    b = ((_e211 - _e212) * _e214);
    let _e216 = a;
    let _e217 = b;
    nearT = min(_e216, _e217);
    let _e219 = a;
    let _e220 = b;
    farT = max(_e219, _e220);
    let _e223 = nearT[0u];
    let _e225 = nearT[1u];
    let _e227 = nearT[2u];
    enter = max(0f, max(_e223, max(_e225, _e227)));
    let _e232 = farT[0u];
    let _e234 = farT[1u];
    let _e236 = farT[2u];
    leave = min(1f, min(_e232, min(_e234, _e236)));
    let _e240 = leave;
    let _e241 = enter;
    if (_e240 <= _e241) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e244 = (*lower)[3u];
    let _e246 = scale;
    p = floor((vec4(_e244) / _e246));
    let _e250 = (*upper)[3u];
    let _e252 = scale;
    q = floor((vec4(_e250) / _e252));
    let _e255 = p;
    let _e256 = p;
    p = ((_e255 - (floor((_e256 / vec4(64f))) * 64f)) / vec4(63f));
    let _e264 = q;
    let _e265 = q;
    q = ((_e264 - (floor((_e265 / vec4(64f))) * 64f)) / vec4(63f));
    let _e273 = hi_1;
    let _e274 = lo_1;
    extent = ((_e273 - _e274) + vec3<f32>(0f, 0f, 128f));
    let _e277 = lo_1;
    let _e278 = p;
    let _e280 = extent;
    lightA = (_e277 + (_e278.xyz * _e280));
    let _e283 = lo_1;
    let _e284 = q;
    let _e286 = extent;
    lightB = (_e283 + (_e284.xyz * _e286));
    let _e290 = hi_1[2u];
    let _e292 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e290 - _e292) * 0.4f)));
    let _e297 = (*ray);
    distanceToSurface = max(length(_e297), 0.0001f);
    let _e300 = (*ray);
    let _e301 = distanceToSurface;
    direction = (_e300 / vec3(_e301));
    let _e304 = leave;
    let _e305 = enter;
    strideT = ((_e304 - _e305) * 0.25f);
    let _e308 = distanceToSurface;
    let _e309 = strideT;
    let _e311 = (*extinction);
    stepStops = ((_e308 * _e309) * _e311);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e313 = lo_1;
    let _e314 = (*lamp);
    let _e317 = (*lamp)[3u];
    gridLo = max(_e313, (_e314.xyz - vec3(_e317)));
    let _e321 = hi_1;
    let _e322 = (*lamp);
    let _e325 = (*lamp)[3u];
    gridHi = min(_e321, (_e322.xyz + vec3(_e325)));
    let _e329 = gridHi;
    let _e330 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e329 - _e330), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e334 = i;
        if (_e334 < 4i) {
            let _e336 = (*eye);
            let _e337 = (*ray);
            let _e338 = enter;
            let _e339 = i;
            let _e342 = strideT;
            pos = (_e336 + (_e337 * (_e338 + ((f32(_e339) + 0.5f) * _e342))));
            let _e348 = hi_1[2u];
            let _e350 = pos[2u];
            height = max((_e348 - _e350), 0f);
            let _e353 = pos;
            fold = sin(dot(_e353, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e356 = fold;
            let _e357 = pos;
            let _e359 = fold;
            strata = (_e356 * sin((dot(_e357, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e359)));
            let _e363 = height;
            let _e364 = strata;
            layer = max(0f, (_e363 * (1f + (0.32f * _e364))));
            let _e369 = edge;
            let _e370 = layer;
            let _e372 = height;
            let _e378 = strata;
            density = ((smoothstep(0f, _e369, _e370) * (0.78f + (0.42f * min((_e372 / 64f), 1f)))) * (1f + (0.22f * _e378)));
            let _e382 = transmission;
            let _e383 = stepStops;
            let _e385 = density;
            nextT = (_e382 * exp2((-(_e383) * _e385)));
            let _e389 = lightA;
            let _e390 = pos;
            da = (_e389 - _e390);
            let _e392 = lightB;
            let _e393 = pos;
            db = (_e392 - _e393);
            let _e395 = da;
            let _e396 = da;
            fallA = (16384f / (16384f + dot(_e395, _e396)));
            let _e400 = db;
            let _e401 = db;
            fallB = (16384f / (16384f + dot(_e400, _e401)));
            let _e406 = p[3u];
            let _e407 = fallA;
            let _e409 = direction;
            let _e410 = da;
            let _e413 = fallA;
            let _e420 = q[3u];
            let _e421 = fallB;
            let _e423 = direction;
            let _e424 = db;
            let _e427 = fallB;
            direct = (((_e406 * _e407) * (1f + (((0.65f * dot(_e409, _e410)) * sqrt(_e413)) / 128f))) + ((_e420 * _e421) * (1f + (((0.65f * dot(_e423, _e424)) * sqrt(_e427)) / 128f))));
            let _e435 = p[3u];
            let _e437 = q[3u];
            let _e441 = direct;
            source = ((1f - (0.12f * max(_e435, _e437))) + (1.1f * _e441));
            let _e444 = transmission;
            let _e445 = nextT;
            let _e447 = source;
            let _e449 = scatter;
            scatter = (_e449 + ((_e444 - _e445) * _e447));
            let _e451 = (*lamp);
            let _e453 = pos;
            toLamp = (_e451.xyz - _e453);
            let _e455 = toLamp;
            let _e456 = toLamp;
            d2_ = dot(_e455, _e456);
            let _e459 = (*lamp)[3u];
            let _e460 = (_e459 > 0f);
            phi_648_ = _e460;
            if _e460 {
                let _e461 = d2_;
                let _e463 = (*lamp)[3u];
                let _e465 = (*lamp)[3u];
                phi_648_ = (_e461 < (_e463 * _e465));
            }
            let _e469 = phi_648_;
            if _e469 {
                let _e470 = pos;
                let _e471 = gridLo;
                let _e473 = gridScale;
                uv_1 = clamp((((_e470 - _e471) * _e473) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e477 = uv_1;
                cell = min(floor(_e477), vec3<f32>(6f, 6f, 1f));
                let _e480 = uv_1;
                let _e481 = cell;
                w = (_e480 - _e481);
                let _e484 = cell[0u];
                x = i32(_e484);
                let _e486 = x;
                if (_e486 < 4i) {
                    let _e488 = x;
                    let _e491 = (*maskA)[(_e488 & 3i)];
                    local = _e491;
                } else {
                    let _e492 = x;
                    let _e495 = (*maskB)[(_e492 & 3i)];
                    local = _e495;
                }
                let _e496 = local;
                a0_ = _e496;
                let _e497 = x;
                if (_e497 < 3i) {
                    let _e499 = x;
                    let _e503 = (*maskA)[((_e499 + 1i) & 3i)];
                    local_1 = _e503;
                } else {
                    let _e504 = x;
                    let _e508 = (*maskB)[((_e504 + 1i) & 3i)];
                    local_1 = _e508;
                }
                let _e509 = local_1;
                a1_ = _e509;
                let _e510 = a0_;
                let _e511 = a1_;
                let _e512 = a0_;
                let _e513 = a1_;
                let _e516 = cell[1u];
                let _e519 = cell[2u];
                packedBits = ((vec4<f32>(_e510, _e511, _e512, _e513) * exp2((-(_e516) - (8f * _e519)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e525 = packedBits;
                bits = floor(_e525);
                let _e527 = bits;
                shifted = floor((_e527 * 0.5f));
                let _e530 = bits;
                let _e531 = shifted;
                let _e534 = shifted;
                let _e535 = shifted;
                let _e541 = w[1u];
                vis = mix((_e530 - (_e531 * 2f)), (_e534 - (floor((_e535 * 0.5f)) * 2f)), vec4(_e541));
                let _e544 = vis;
                let _e546 = vis;
                let _e549 = w[0u];
                slices = mix(_e544.xz, _e546.yw, vec2(_e549));
                let _e553 = slices[0u];
                let _e555 = slices[1u];
                let _e557 = w[2u];
                visibility = mix(_e553, _e555, _e557);
                let _e559 = d2_;
                let _e561 = (*lamp)[3u];
                let _e563 = (*lamp)[3u];
                radial = (1f - (_e559 / (_e561 * _e563)));
                let _e567 = direction;
                let _e568 = toLamp;
                let _e570 = d2_;
                mu = (dot(_e567, _e568) / sqrt((_e570 + 64f)));
                let _e574 = mu;
                denom = (1.2025f - (0.9f * _e574));
                let _e577 = denom;
                let _e578 = denom;
                phase = (0.7975f / (_e577 * sqrt(_e578)));
                let _e582 = transmission;
                let _e583 = nextT;
                let _e585 = visibility;
                let _e587 = radial;
                let _e589 = radial;
                let _e591 = phase;
                let _e593 = shaft;
                shaft = (_e593 + (((((_e582 - _e583) * _e585) * _e587) * _e589) * _e591));
            }
            let _e595 = nextT;
            transmission = _e595;
            continue;
        } else {
            break;
        }
        continuing {
            let _e596 = i;
            i = (_e596 + 1i);
        }
    }
    let _e598 = transmission;
    let _e599 = scatter;
    let _e600 = shaft;
    return vec3<f32>(_e598, _e599, _e600);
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
    var frag_color: vec4<f32>;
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
    var phi_976_: bool;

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
    param_10 = 0u;
    let _e229 = frag_tex_coord0_1;
    param_11 = _e229;
    param_12 = 0i;
    let _e230 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e230;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e235 = sampledColor0_;
    let _e236 = frag_color;
    color0_ = (_e235 * _e236);
    let _e238 = color0_;
    base = _e238;
    if override_type_3_ {
        let _e240 = color0_[3u];
        if (_e240 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e243 = color0_[3u];
            if (_e243 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e246 = color0_[3u];
                if (_e246 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e248 = color0_;
    base = _e248;
    phi_976_ = override_type_3_3;
    if override_type_3_3 {
        let _e250 = unnamed.worldLightParams;
        phi_976_ = any((_e250.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e255 = phi_976_;
    if _e255 {
        let _e258 = unnamed.worldLightParams[1u];
        wetness = clamp(_e258, 0f, 1f);
        let _e262 = unnamed.worldLightParams[2u];
        frost = clamp(_e262, 0f, 1f);
        let _e264 = base;
        luminance = dot(_e264.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e267 = wetness;
        let _e269 = base;
        let _e271 = (_e269.xyz * mix(1f, 0.82f, _e267));
        base[0u] = _e271.x;
        base[1u] = _e271.y;
        base[2u] = _e271.z;
        let _e278 = base;
        let _e280 = luminance;
        let _e282 = luminance;
        let _e284 = luminance;
        let _e286 = frost;
        let _e289 = mix(_e278.xyz, vec3<f32>((_e280 * 0.88f), (_e282 * 0.94f), _e284), vec3((_e286 * 0.55f)));
        base[0u] = _e289.x;
        base[1u] = _e289.y;
        base[2u] = _e289.z;
    }
    let _e298 = unnamed.materialFactors[0u];
    if (_e298 >= 0f) {
        let _e301 = unnamed.materialBaseColor;
        let _e302 = base;
        base = (_e302 * _e301);
    }
    let _e304 = color0_;
    let _e307 = unnamed.emissionRadiance;
    let _e310 = base;
    let _e312 = (_e310.xyz + (_e304.xyz * _e307.xyz));
    base[0u] = _e312.x;
    base[1u] = _e312.y;
    base[2u] = _e312.z;
    let _e319 = wired_advanced_fog_enabled_u0028_();
    if _e319 {
        let _e320 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e320;
        if override_type_3_4 {
            let _e321 = fogAmount;
            let _e323 = base;
            let _e325 = (_e323.xyz * (1f - _e321));
            base[0u] = _e325.x;
            base[1u] = _e325.y;
            base[2u] = _e325.z;
        } else {
            if override_type_3_5 {
                let _e332 = fogAmount;
                let _e334 = base;
                base = (_e334 * (1f - _e332));
            } else {
                if override_type_3_6 {
                    let _e336 = fogAmount;
                    let _e339 = base[3u];
                    base[3u] = (_e339 * (1f - _e336));
                } else {
                    let _e342 = base;
                    let _e345 = unnamed.advancedFogColorDensity;
                    let _e347 = fogAmount;
                    let _e349 = mix(_e342.xyz, _e345.xyz, vec3(_e347));
                    base[0u] = _e349.x;
                    base[1u] = _e349.y;
                    base[2u] = _e349.z;
                }
            }
        }
    } else {
        if override_type_3_7 {
            let _e356 = base;
            let _e359 = fog[3u];
            let _e361 = (_e356.xyz * (1f - _e359));
            base[0u] = _e361.x;
            base[1u] = _e361.y;
            base[2u] = _e361.z;
        } else {
            if override_type_3_8 {
                let _e368 = base;
                let _e370 = fog[3u];
                base = (_e368 * (1f - _e370));
            } else {
                if override_type_3_9 {
                    let _e374 = base[3u];
                    let _e376 = fog[3u];
                    base[3u] = (_e374 * (1f - _e376));
                } else {
                    let _e380 = base;
                    let _e381 = fog;
                    let _e383 = fog[3u];
                    base = mix(_e380, _e381, vec4(_e383));
                }
            }
        }
    }
    if override_type_3_10 {
        let _e387 = base[3u];
        if (_e387 == 0f) {
            discard;
        }
    } else {
        if override_type_3_11 {
            let _e389 = base;
            let _e391 = base;
            if (dot(_e389.xyz, _e391.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e395 = gl_FragCoord_1;
    let _e400 = unnamed.packed_indices[1i][0u];
    let _e406 = unnamed.packed_indices[1i][0u];
    let _e411 = textureDimensions(wired_bindless_images[(_e400 & 4095u)], 0i);
    screenUV = (_e395.xy / vec2<f32>(vec2<i32>(_e411)));
    let _e418 = unnamed.packed_indices[1i][0u];
    let _e424 = unnamed.packed_indices[1i][0u];
    let _e429 = screenUV;
    let _e430 = textureSample(wired_bindless_images[(_e418 & 4095u)], wired_bindless_samplers[((_e424 >> bitcast<u32>(12i)) & 255u)], _e429);
    sceneDepth = _e430.x;
    let _e433 = gl_FragCoord_1[2u];
    fragDepth = _e433;
    let _e434 = fragDepth;
    let _e435 = sceneDepth;
    depthDiff = (_e434 - _e435);
    let _e438 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e438);
    let _e440 = fadeFactor;
    let _e442 = base[3u];
    base[3u] = (_e442 * _e440);
    let _e445 = fadeFactor;
    let _e446 = base;
    let _e448 = (_e446.xyz * _e445);
    base[0u] = _e448.x;
    base[1u] = _e448.y;
    base[2u] = _e448.z;
    let _e455 = base;
    out_color = _e455;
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
