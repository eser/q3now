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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e126 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e126 + 0.5f));
    let _e131 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e133 = fogType;
    let _e136 = fogType;
    return (((_e131 > 0.5f) && (_e133 >= 1i)) && (_e136 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e126 = wired_advanced_fog_enabled_u0028_();
    if !(_e126) {
        return 0f;
    }
    let _e129 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e129, 0.000001f));
    let _e134 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e134 + 0.5f));
    let _e137 = fogType_1;
    if (_e137 == 1i) {
        let _e141 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e141 <= 0f) {
            return 0f;
        }
        let _e143 = viewDepth;
        let _e146 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e143 / _e146), 0f, 1f);
    }
    let _e151 = unnamed.advancedFogColorDensity[3u];
    let _e153 = viewDepth;
    opticalDepth = (max(_e151, 0f) * _e153);
    let _e155 = fogType_1;
    if (_e155 == 2i) {
        let _e157 = opticalDepth;
        return clamp((1f - exp(-(_e157))), 0f, 1f);
    }
    let _e162 = opticalDepth;
    let _e163 = opticalDepth;
    return clamp((1f - exp(-((_e162 * _e163)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e126 = (*rgb);
    let _e129 = unnamed.worldLightParams[0u];
    boosted = (_e126 * _e129);
    let _e132 = boosted[0u];
    let _e134 = boosted[1u];
    let _e136 = boosted[2u];
    peak = max(_e132, max(_e134, _e136));
    let _e139 = peak;
    if (_e139 > 1f) {
        let _e141 = peak;
        let _e142 = boosted;
        boosted = (_e142 / vec3(_e141));
    }
    let _e145 = boosted;
    return _e145;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e127 = (*c);
    (*c) = max(_e127, vec3<f32>(0f, 0f, 0f));
    let _e129 = (*c);
    cutoff = (_e129 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e131 = (*c);
    lo = (_e131 / vec3(12.92f));
    let _e134 = (*c);
    hi = pow(((_e134 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e139 = hi;
    let _e140 = lo;
    let _e141 = cutoff;
    return mix(_e139, _e140, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e141));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e129 = (*role);
    let _e131 = (*role);
    let _e136 = unnamed.packed_indices[(_e129 / 4u)][(_e131 % 4u)];
    let _e139 = (*role);
    let _e141 = (*role);
    let _e146 = unnamed.packed_indices[(_e139 / 4u)][(_e141 % 4u)];
    let _e151 = (*uv);
    let _e152 = textureSample(wired_bindless_images[(_e136 & 4095u)], wired_bindless_samplers[((_e146 >> bitcast<u32>(12i)) & 255u)], _e151);
    c_1 = _e152;
    let _e153 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e153))) == 0i) {
        let _e158 = c_1;
        param = _e158.xyz;
        let _e160 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e160.x;
        c_1[1u] = _e160.y;
        c_1[2u] = _e160.z;
    }
    let _e167 = (*slot);
    if (lightmap_slot == (_e167 + 1i)) {
        let _e170 = c_1;
        param_1 = _e170.xyz;
        let _e172 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e172.x;
        c_1[1u] = _e172.y;
        c_1[2u] = _e172.z;
    }
    let _e179 = c_1;
    return _e179;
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

    let _e191 = (*lower);
    lo_1 = _e191.xyz;
    let _e193 = (*upper);
    hi_1 = _e193.xyz;
    let _e195 = (*ray);
    let _e198 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e195)) / max(abs(_e198), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e202 = lo_1;
    let _e203 = (*eye);
    let _e205 = inv;
    a = ((_e202 - _e203) * _e205);
    let _e207 = hi_1;
    let _e208 = (*eye);
    let _e210 = inv;
    b = ((_e207 - _e208) * _e210);
    let _e212 = a;
    let _e213 = b;
    nearT = min(_e212, _e213);
    let _e215 = a;
    let _e216 = b;
    farT = max(_e215, _e216);
    let _e219 = nearT[0u];
    let _e221 = nearT[1u];
    let _e223 = nearT[2u];
    enter = max(0f, max(_e219, max(_e221, _e223)));
    let _e228 = farT[0u];
    let _e230 = farT[1u];
    let _e232 = farT[2u];
    leave = min(1f, min(_e228, min(_e230, _e232)));
    let _e236 = leave;
    let _e237 = enter;
    if (_e236 <= _e237) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e240 = (*lower)[3u];
    let _e242 = scale;
    p = floor((vec4(_e240) / _e242));
    let _e246 = (*upper)[3u];
    let _e248 = scale;
    q = floor((vec4(_e246) / _e248));
    let _e251 = p;
    let _e252 = p;
    p = ((_e251 - (floor((_e252 / vec4(64f))) * 64f)) / vec4(63f));
    let _e260 = q;
    let _e261 = q;
    q = ((_e260 - (floor((_e261 / vec4(64f))) * 64f)) / vec4(63f));
    let _e269 = hi_1;
    let _e270 = lo_1;
    extent = ((_e269 - _e270) + vec3<f32>(0f, 0f, 128f));
    let _e273 = lo_1;
    let _e274 = p;
    let _e276 = extent;
    lightA = (_e273 + (_e274.xyz * _e276));
    let _e279 = lo_1;
    let _e280 = q;
    let _e282 = extent;
    lightB = (_e279 + (_e280.xyz * _e282));
    let _e286 = hi_1[2u];
    let _e288 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e286 - _e288) * 0.4f)));
    let _e293 = (*ray);
    distanceToSurface = max(length(_e293), 0.0001f);
    let _e296 = (*ray);
    let _e297 = distanceToSurface;
    direction = (_e296 / vec3(_e297));
    let _e300 = leave;
    let _e301 = enter;
    strideT = ((_e300 - _e301) * 0.25f);
    let _e304 = distanceToSurface;
    let _e305 = strideT;
    let _e307 = (*extinction);
    stepStops = ((_e304 * _e305) * _e307);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e309 = lo_1;
    let _e310 = (*lamp);
    let _e313 = (*lamp)[3u];
    gridLo = max(_e309, (_e310.xyz - vec3(_e313)));
    let _e317 = hi_1;
    let _e318 = (*lamp);
    let _e321 = (*lamp)[3u];
    gridHi = min(_e317, (_e318.xyz + vec3(_e321)));
    let _e325 = gridHi;
    let _e326 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e325 - _e326), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e330 = i;
        if (_e330 < 4i) {
            let _e332 = (*eye);
            let _e333 = (*ray);
            let _e334 = enter;
            let _e335 = i;
            let _e338 = strideT;
            pos = (_e332 + (_e333 * (_e334 + ((f32(_e335) + 0.5f) * _e338))));
            let _e344 = hi_1[2u];
            let _e346 = pos[2u];
            height = max((_e344 - _e346), 0f);
            let _e349 = pos;
            fold = sin(dot(_e349, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e352 = fold;
            let _e353 = pos;
            let _e355 = fold;
            strata = (_e352 * sin((dot(_e353, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e355)));
            let _e359 = height;
            let _e360 = strata;
            layer = max(0f, (_e359 * (1f + (0.32f * _e360))));
            let _e365 = edge;
            let _e366 = layer;
            let _e368 = height;
            let _e374 = strata;
            density = ((smoothstep(0f, _e365, _e366) * (0.78f + (0.42f * min((_e368 / 64f), 1f)))) * (1f + (0.22f * _e374)));
            let _e378 = transmission;
            let _e379 = stepStops;
            let _e381 = density;
            nextT = (_e378 * exp2((-(_e379) * _e381)));
            let _e385 = lightA;
            let _e386 = pos;
            da = (_e385 - _e386);
            let _e388 = lightB;
            let _e389 = pos;
            db = (_e388 - _e389);
            let _e391 = da;
            let _e392 = da;
            fallA = (16384f / (16384f + dot(_e391, _e392)));
            let _e396 = db;
            let _e397 = db;
            fallB = (16384f / (16384f + dot(_e396, _e397)));
            let _e402 = p[3u];
            let _e403 = fallA;
            let _e405 = direction;
            let _e406 = da;
            let _e409 = fallA;
            let _e416 = q[3u];
            let _e417 = fallB;
            let _e419 = direction;
            let _e420 = db;
            let _e423 = fallB;
            direct = (((_e402 * _e403) * (1f + (((0.65f * dot(_e405, _e406)) * sqrt(_e409)) / 128f))) + ((_e416 * _e417) * (1f + (((0.65f * dot(_e419, _e420)) * sqrt(_e423)) / 128f))));
            let _e431 = p[3u];
            let _e433 = q[3u];
            let _e437 = direct;
            source = ((1f - (0.12f * max(_e431, _e433))) + (1.1f * _e437));
            let _e440 = transmission;
            let _e441 = nextT;
            let _e443 = source;
            let _e445 = scatter;
            scatter = (_e445 + ((_e440 - _e441) * _e443));
            let _e447 = (*lamp);
            let _e449 = pos;
            toLamp = (_e447.xyz - _e449);
            let _e451 = toLamp;
            let _e452 = toLamp;
            d2_ = dot(_e451, _e452);
            let _e455 = (*lamp)[3u];
            let _e456 = (_e455 > 0f);
            phi_648_ = _e456;
            if _e456 {
                let _e457 = d2_;
                let _e459 = (*lamp)[3u];
                let _e461 = (*lamp)[3u];
                phi_648_ = (_e457 < (_e459 * _e461));
            }
            let _e465 = phi_648_;
            if _e465 {
                let _e466 = pos;
                let _e467 = gridLo;
                let _e469 = gridScale;
                uv_1 = clamp((((_e466 - _e467) * _e469) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e473 = uv_1;
                cell = min(floor(_e473), vec3<f32>(6f, 6f, 1f));
                let _e476 = uv_1;
                let _e477 = cell;
                w = (_e476 - _e477);
                let _e480 = cell[0u];
                x = i32(_e480);
                let _e482 = x;
                if (_e482 < 4i) {
                    let _e484 = x;
                    let _e487 = (*maskA)[(_e484 & 3i)];
                    local = _e487;
                } else {
                    let _e488 = x;
                    let _e491 = (*maskB)[(_e488 & 3i)];
                    local = _e491;
                }
                let _e492 = local;
                a0_ = _e492;
                let _e493 = x;
                if (_e493 < 3i) {
                    let _e495 = x;
                    let _e499 = (*maskA)[((_e495 + 1i) & 3i)];
                    local_1 = _e499;
                } else {
                    let _e500 = x;
                    let _e504 = (*maskB)[((_e500 + 1i) & 3i)];
                    local_1 = _e504;
                }
                let _e505 = local_1;
                a1_ = _e505;
                let _e506 = a0_;
                let _e507 = a1_;
                let _e508 = a0_;
                let _e509 = a1_;
                let _e512 = cell[1u];
                let _e515 = cell[2u];
                packedBits = ((vec4<f32>(_e506, _e507, _e508, _e509) * exp2((-(_e512) - (8f * _e515)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e521 = packedBits;
                bits = floor(_e521);
                let _e523 = bits;
                shifted = floor((_e523 * 0.5f));
                let _e526 = bits;
                let _e527 = shifted;
                let _e530 = shifted;
                let _e531 = shifted;
                let _e537 = w[1u];
                vis = mix((_e526 - (_e527 * 2f)), (_e530 - (floor((_e531 * 0.5f)) * 2f)), vec4(_e537));
                let _e540 = vis;
                let _e542 = vis;
                let _e545 = w[0u];
                slices = mix(_e540.xz, _e542.yw, vec2(_e545));
                let _e549 = slices[0u];
                let _e551 = slices[1u];
                let _e553 = w[2u];
                visibility = mix(_e549, _e551, _e553);
                let _e555 = d2_;
                let _e557 = (*lamp)[3u];
                let _e559 = (*lamp)[3u];
                radial = (1f - (_e555 / (_e557 * _e559)));
                let _e563 = direction;
                let _e564 = toLamp;
                let _e566 = d2_;
                mu = (dot(_e563, _e564) / sqrt((_e566 + 64f)));
                let _e570 = mu;
                denom = (1.2025f - (0.9f * _e570));
                let _e573 = denom;
                let _e574 = denom;
                phase = (0.7975f / (_e573 * sqrt(_e574)));
                let _e578 = transmission;
                let _e579 = nextT;
                let _e581 = visibility;
                let _e583 = radial;
                let _e585 = radial;
                let _e587 = phase;
                let _e589 = shaft;
                shaft = (_e589 + (((((_e578 - _e579) * _e581) * _e583) * _e585) * _e587));
            }
            let _e591 = nextT;
            transmission = _e591;
            continue;
        } else {
            break;
        }
        continuing {
            let _e592 = i;
            i = (_e592 + 1i);
        }
    }
    let _e594 = transmission;
    let _e595 = scatter;
    let _e596 = shaft;
    return vec3<f32>(_e594, _e595, _e596);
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
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_1017_: bool;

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
    let _e228 = frag_color0In_1;
    param_10 = _e228.xyz;
    let _e230 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e232 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e230.x, _e230.y, _e230.z, _e232);
    param_11 = 0u;
    let _e237 = frag_tex_coord0_1;
    param_12 = _e237;
    param_13 = 0i;
    let _e238 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e238;
    param_14 = 1u;
    let _e239 = frag_tex_coord1_1;
    param_15 = _e239;
    param_16 = 1i;
    let _e240 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e240;
    let _e241 = sampledColor0_;
    let _e242 = frag_color0_;
    color0_ = (_e241 * _e242);
    if override_type_3_ {
        let _e244 = sampledColor1_;
        color1_ = _e244;
        let _e245 = color0_;
        let _e247 = color1_;
        let _e249 = (_e245.xyz + _e247.xyz);
        let _e251 = color0_[3u];
        let _e253 = color1_[3u];
        base = vec4<f32>(_e249.x, _e249.y, _e249.z, (_e251 * _e253));
    } else {
        if override_type_3_1 {
            let _e259 = sampledColor1_;
            let _e260 = frag_color0_;
            color1_1 = (_e259 * _e260);
            let _e262 = color0_;
            let _e264 = color1_1;
            let _e266 = (_e262.xyz + _e264.xyz);
            let _e268 = color0_[3u];
            let _e270 = color1_1[3u];
            base = vec4<f32>(_e266.x, _e266.y, _e266.z, (_e268 * _e270));
        } else {
            let _e276 = sampledColor1_;
            color1_2 = _e276;
            let _e277 = color0_;
            let _e279 = color1_2;
            let _e281 = (_e277.xyz * _e279.xyz);
            base[0u] = _e281.x;
            base[1u] = _e281.y;
            base[2u] = _e281.z;
            let _e289 = color0_[3u];
            let _e291 = color1_2[3u];
            base[3u] = (_e289 * _e291);
        }
    }
    phi_1017_ = override_type_3_2;
    if override_type_3_2 {
        let _e295 = unnamed.worldLightParams;
        phi_1017_ = any((_e295.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e300 = phi_1017_;
    if _e300 {
        let _e303 = unnamed.worldLightParams[1u];
        wetness = clamp(_e303, 0f, 1f);
        let _e307 = unnamed.worldLightParams[2u];
        frost = clamp(_e307, 0f, 1f);
        let _e309 = base;
        luminance = dot(_e309.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e312 = wetness;
        let _e314 = base;
        let _e316 = (_e314.xyz * mix(1f, 0.82f, _e312));
        base[0u] = _e316.x;
        base[1u] = _e316.y;
        base[2u] = _e316.z;
        let _e323 = base;
        let _e325 = luminance;
        let _e327 = luminance;
        let _e329 = luminance;
        let _e331 = frost;
        let _e334 = mix(_e323.xyz, vec3<f32>((_e325 * 0.88f), (_e327 * 0.94f), _e329), vec3((_e331 * 0.55f)));
        base[0u] = _e334.x;
        base[1u] = _e334.y;
        base[2u] = _e334.z;
    }
    let _e343 = unnamed.materialFactors[0u];
    if (_e343 >= 0f) {
        let _e346 = unnamed.materialBaseColor;
        let _e347 = base;
        base = (_e347 * _e346);
    }
    let _e349 = color0_;
    let _e352 = unnamed.emissionRadiance;
    let _e355 = base;
    let _e357 = (_e355.xyz + (_e349.xyz * _e352.xyz));
    base[0u] = _e357.x;
    base[1u] = _e357.y;
    base[2u] = _e357.z;
    let _e364 = wired_advanced_fog_enabled_u0028_();
    if _e364 {
        let _e365 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e365;
        if override_type_3_3 {
            let _e366 = fogAmount;
            let _e368 = base;
            let _e370 = (_e368.xyz * (1f - _e366));
            base[0u] = _e370.x;
            base[1u] = _e370.y;
            base[2u] = _e370.z;
        } else {
            if override_type_3_4 {
                let _e377 = fogAmount;
                let _e379 = base;
                base = (_e379 * (1f - _e377));
            } else {
                if override_type_3_5 {
                    let _e381 = fogAmount;
                    let _e384 = base[3u];
                    base[3u] = (_e384 * (1f - _e381));
                } else {
                    let _e387 = base;
                    let _e390 = unnamed.advancedFogColorDensity;
                    let _e392 = fogAmount;
                    let _e394 = mix(_e387.xyz, _e390.xyz, vec3(_e392));
                    base[0u] = _e394.x;
                    base[1u] = _e394.y;
                    base[2u] = _e394.z;
                }
            }
        }
    } else {
        if override_type_3_6 {
            let _e401 = base;
            let _e404 = fog[3u];
            let _e406 = (_e401.xyz * (1f - _e404));
            base[0u] = _e406.x;
            base[1u] = _e406.y;
            base[2u] = _e406.z;
        } else {
            if override_type_3_7 {
                let _e413 = base;
                let _e415 = fog[3u];
                base = (_e413 * (1f - _e415));
            } else {
                if override_type_3_8 {
                    let _e419 = base[3u];
                    let _e421 = fog[3u];
                    base[3u] = (_e419 * (1f - _e421));
                } else {
                    let _e425 = base;
                    let _e426 = fog;
                    let _e428 = fog[3u];
                    base = mix(_e425, _e426, vec4(_e428));
                }
            }
        }
    }
    if override_type_3_9 {
        let _e432 = base[3u];
        if (_e432 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e434 = base;
            let _e436 = base;
            if (dot(_e434.xyz, _e436.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e440 = base;
    out_color = _e440;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e11 = out_color;
    return _e11;
}
