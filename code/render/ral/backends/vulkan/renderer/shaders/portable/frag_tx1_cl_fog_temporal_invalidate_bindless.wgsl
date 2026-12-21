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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_: bool = (tex_mode == 1i);
override override_type_6_1: bool = (tex_mode == 2i);
override override_type_6_2: bool = (override_type_6_ || override_type_6_1);
override override_type_6_3: bool = (tex_mode == 3i);
override override_type_6_4: bool = (tex_mode == 4i);
override override_type_6_5: bool = (tex_mode == 5i);
override override_type_6_6: bool = (tex_mode == 6i);
override override_type_6_7: bool = (tex_mode == 7i);
override override_type_6_8: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_9: bool = (acff == 1i);
override override_type_6_10: bool = (acff == 2i);
override override_type_6_11: bool = (acff == 3i);
override override_type_6_12: bool = (acff == 1i);
override override_type_6_13: bool = (acff == 2i);
override override_type_6_14: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_15: bool = (discard_mode == 1i);
override override_type_6_16: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e140 = (*sceneColor)[0u];
    let _e142 = (*sceneColor)[1u];
    let _e144 = (*sceneColor)[2u];
    let _e149 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e140, max(_e142, _e144)), 0f, 1f), 0f, 0f, clamp(_e149, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e140 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e140 + 0.5f));
    let _e145 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e147 = fogType;
    let _e150 = fogType;
    return (((_e145 > 0.5f) && (_e147 >= 1i)) && (_e150 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e140 = wired_advanced_fog_enabled_u0028_();
    if !(_e140) {
        return 0f;
    }
    let _e143 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e143, 0.000001f));
    let _e148 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e148 + 0.5f));
    let _e151 = fogType_1;
    if (_e151 == 1i) {
        let _e155 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e155 <= 0f) {
            return 0f;
        }
        let _e157 = viewDepth;
        let _e160 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e157 / _e160), 0f, 1f);
    }
    let _e165 = unnamed.advancedFogColorDensity[3u];
    let _e167 = viewDepth;
    opticalDepth = (max(_e165, 0f) * _e167);
    let _e169 = fogType_1;
    if (_e169 == 2i) {
        let _e171 = opticalDepth;
        return clamp((1f - exp(-(_e171))), 0f, 1f);
    }
    let _e176 = opticalDepth;
    let _e177 = opticalDepth;
    return clamp((1f - exp(-((_e176 * _e177)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e140 = (*rgb);
    let _e143 = unnamed.worldLightParams[0u];
    boosted = (_e140 * _e143);
    let _e146 = boosted[0u];
    let _e148 = boosted[1u];
    let _e150 = boosted[2u];
    peak = max(_e146, max(_e148, _e150));
    let _e153 = peak;
    if (_e153 > 1f) {
        let _e155 = peak;
        let _e156 = boosted;
        boosted = (_e156 / vec3(_e155));
    }
    let _e159 = boosted;
    return _e159;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e141 = (*c);
    (*c) = max(_e141, vec3<f32>(0f, 0f, 0f));
    let _e143 = (*c);
    cutoff = (_e143 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e145 = (*c);
    lo = (_e145 / vec3(12.92f));
    let _e148 = (*c);
    hi = pow(((_e148 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e153 = hi;
    let _e154 = lo;
    let _e155 = cutoff;
    return mix(_e153, _e154, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e155));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e143 = (*role);
    let _e145 = (*role);
    let _e150 = unnamed.packed_indices[(_e143 / 4u)][(_e145 % 4u)];
    let _e153 = (*role);
    let _e155 = (*role);
    let _e160 = unnamed.packed_indices[(_e153 / 4u)][(_e155 % 4u)];
    let _e165 = (*uv);
    let _e166 = textureSample(wired_bindless_images[(_e150 & 4095u)], wired_bindless_samplers[((_e160 >> bitcast<u32>(12i)) & 255u)], _e165);
    c_1 = _e166;
    let _e167 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e167))) == 0i) {
        let _e172 = c_1;
        param = _e172.xyz;
        let _e174 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e174.x;
        c_1[1u] = _e174.y;
        c_1[2u] = _e174.z;
    }
    let _e181 = (*slot);
    if (lightmap_slot == (_e181 + 1i)) {
        let _e184 = c_1;
        param_1 = _e184.xyz;
        let _e186 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e186.x;
        c_1[1u] = _e186.y;
        c_1[2u] = _e186.z;
    }
    let _e193 = c_1;
    return _e193;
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
    var phi_672_: bool;

    let _e205 = (*lower);
    lo_1 = _e205.xyz;
    let _e207 = (*upper);
    hi_1 = _e207.xyz;
    let _e209 = (*ray);
    let _e212 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e209)) / max(abs(_e212), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e216 = lo_1;
    let _e217 = (*eye);
    let _e219 = inv;
    a = ((_e216 - _e217) * _e219);
    let _e221 = hi_1;
    let _e222 = (*eye);
    let _e224 = inv;
    b = ((_e221 - _e222) * _e224);
    let _e226 = a;
    let _e227 = b;
    nearT = min(_e226, _e227);
    let _e229 = a;
    let _e230 = b;
    farT = max(_e229, _e230);
    let _e233 = nearT[0u];
    let _e235 = nearT[1u];
    let _e237 = nearT[2u];
    enter = max(0f, max(_e233, max(_e235, _e237)));
    let _e242 = farT[0u];
    let _e244 = farT[1u];
    let _e246 = farT[2u];
    leave = min(1f, min(_e242, min(_e244, _e246)));
    let _e250 = leave;
    let _e251 = enter;
    if (_e250 <= _e251) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e254 = (*lower)[3u];
    let _e256 = scale;
    p = floor((vec4(_e254) / _e256));
    let _e260 = (*upper)[3u];
    let _e262 = scale;
    q = floor((vec4(_e260) / _e262));
    let _e265 = p;
    let _e266 = p;
    p = ((_e265 - (floor((_e266 / vec4(64f))) * 64f)) / vec4(63f));
    let _e274 = q;
    let _e275 = q;
    q = ((_e274 - (floor((_e275 / vec4(64f))) * 64f)) / vec4(63f));
    let _e283 = hi_1;
    let _e284 = lo_1;
    extent = ((_e283 - _e284) + vec3<f32>(0f, 0f, 128f));
    let _e287 = lo_1;
    let _e288 = p;
    let _e290 = extent;
    lightA = (_e287 + (_e288.xyz * _e290));
    let _e293 = lo_1;
    let _e294 = q;
    let _e296 = extent;
    lightB = (_e293 + (_e294.xyz * _e296));
    let _e300 = hi_1[2u];
    let _e302 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e300 - _e302) * 0.4f)));
    let _e307 = (*ray);
    distanceToSurface = max(length(_e307), 0.0001f);
    let _e310 = (*ray);
    let _e311 = distanceToSurface;
    direction = (_e310 / vec3(_e311));
    let _e314 = leave;
    let _e315 = enter;
    strideT = ((_e314 - _e315) * 0.25f);
    let _e318 = distanceToSurface;
    let _e319 = strideT;
    let _e321 = (*extinction);
    stepStops = ((_e318 * _e319) * _e321);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e323 = lo_1;
    let _e324 = (*lamp);
    let _e327 = (*lamp)[3u];
    gridLo = max(_e323, (_e324.xyz - vec3(_e327)));
    let _e331 = hi_1;
    let _e332 = (*lamp);
    let _e335 = (*lamp)[3u];
    gridHi = min(_e331, (_e332.xyz + vec3(_e335)));
    let _e339 = gridHi;
    let _e340 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e339 - _e340), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e344 = i;
        if (_e344 < 4i) {
            let _e346 = (*eye);
            let _e347 = (*ray);
            let _e348 = enter;
            let _e349 = i;
            let _e352 = strideT;
            pos = (_e346 + (_e347 * (_e348 + ((f32(_e349) + 0.5f) * _e352))));
            let _e358 = hi_1[2u];
            let _e360 = pos[2u];
            height = max((_e358 - _e360), 0f);
            let _e363 = pos;
            fold = sin(dot(_e363, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e366 = fold;
            let _e367 = pos;
            let _e369 = fold;
            strata = (_e366 * sin((dot(_e367, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e369)));
            let _e373 = height;
            let _e374 = strata;
            layer = max(0f, (_e373 * (1f + (0.32f * _e374))));
            let _e379 = edge;
            let _e380 = layer;
            let _e382 = height;
            let _e388 = strata;
            density = ((smoothstep(0f, _e379, _e380) * (0.78f + (0.42f * min((_e382 / 64f), 1f)))) * (1f + (0.22f * _e388)));
            let _e392 = transmission;
            let _e393 = stepStops;
            let _e395 = density;
            nextT = (_e392 * exp2((-(_e393) * _e395)));
            let _e399 = lightA;
            let _e400 = pos;
            da = (_e399 - _e400);
            let _e402 = lightB;
            let _e403 = pos;
            db = (_e402 - _e403);
            let _e405 = da;
            let _e406 = da;
            fallA = (16384f / (16384f + dot(_e405, _e406)));
            let _e410 = db;
            let _e411 = db;
            fallB = (16384f / (16384f + dot(_e410, _e411)));
            let _e416 = p[3u];
            let _e417 = fallA;
            let _e419 = direction;
            let _e420 = da;
            let _e423 = fallA;
            let _e430 = q[3u];
            let _e431 = fallB;
            let _e433 = direction;
            let _e434 = db;
            let _e437 = fallB;
            direct = (((_e416 * _e417) * (1f + (((0.65f * dot(_e419, _e420)) * sqrt(_e423)) / 128f))) + ((_e430 * _e431) * (1f + (((0.65f * dot(_e433, _e434)) * sqrt(_e437)) / 128f))));
            let _e445 = p[3u];
            let _e447 = q[3u];
            let _e451 = direct;
            source = ((1f - (0.12f * max(_e445, _e447))) + (1.1f * _e451));
            let _e454 = transmission;
            let _e455 = nextT;
            let _e457 = source;
            let _e459 = scatter;
            scatter = (_e459 + ((_e454 - _e455) * _e457));
            let _e461 = (*lamp);
            let _e463 = pos;
            toLamp = (_e461.xyz - _e463);
            let _e465 = toLamp;
            let _e466 = toLamp;
            d2_ = dot(_e465, _e466);
            let _e469 = (*lamp)[3u];
            let _e470 = (_e469 > 0f);
            phi_672_ = _e470;
            if _e470 {
                let _e471 = d2_;
                let _e473 = (*lamp)[3u];
                let _e475 = (*lamp)[3u];
                phi_672_ = (_e471 < (_e473 * _e475));
            }
            let _e479 = phi_672_;
            if _e479 {
                let _e480 = pos;
                let _e481 = gridLo;
                let _e483 = gridScale;
                uv_1 = clamp((((_e480 - _e481) * _e483) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e487 = uv_1;
                cell = min(floor(_e487), vec3<f32>(6f, 6f, 1f));
                let _e490 = uv_1;
                let _e491 = cell;
                w = (_e490 - _e491);
                let _e494 = cell[0u];
                x = i32(_e494);
                let _e496 = x;
                if (_e496 < 4i) {
                    let _e498 = x;
                    let _e501 = (*maskA)[(_e498 & 3i)];
                    local = _e501;
                } else {
                    let _e502 = x;
                    let _e505 = (*maskB)[(_e502 & 3i)];
                    local = _e505;
                }
                let _e506 = local;
                a0_ = _e506;
                let _e507 = x;
                if (_e507 < 3i) {
                    let _e509 = x;
                    let _e513 = (*maskA)[((_e509 + 1i) & 3i)];
                    local_1 = _e513;
                } else {
                    let _e514 = x;
                    let _e518 = (*maskB)[((_e514 + 1i) & 3i)];
                    local_1 = _e518;
                }
                let _e519 = local_1;
                a1_ = _e519;
                let _e520 = a0_;
                let _e521 = a1_;
                let _e522 = a0_;
                let _e523 = a1_;
                let _e526 = cell[1u];
                let _e529 = cell[2u];
                packedBits = ((vec4<f32>(_e520, _e521, _e522, _e523) * exp2((-(_e526) - (8f * _e529)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e535 = packedBits;
                bits = floor(_e535);
                let _e537 = bits;
                shifted = floor((_e537 * 0.5f));
                let _e540 = bits;
                let _e541 = shifted;
                let _e544 = shifted;
                let _e545 = shifted;
                let _e551 = w[1u];
                vis = mix((_e540 - (_e541 * 2f)), (_e544 - (floor((_e545 * 0.5f)) * 2f)), vec4(_e551));
                let _e554 = vis;
                let _e556 = vis;
                let _e559 = w[0u];
                slices = mix(_e554.xz, _e556.yw, vec2(_e559));
                let _e563 = slices[0u];
                let _e565 = slices[1u];
                let _e567 = w[2u];
                visibility = mix(_e563, _e565, _e567);
                let _e569 = d2_;
                let _e571 = (*lamp)[3u];
                let _e573 = (*lamp)[3u];
                radial = (1f - (_e569 / (_e571 * _e573)));
                let _e577 = direction;
                let _e578 = toLamp;
                let _e580 = d2_;
                mu = (dot(_e577, _e578) / sqrt((_e580 + 64f)));
                let _e584 = mu;
                denom = (1.2025f - (0.9f * _e584));
                let _e587 = denom;
                let _e588 = denom;
                phase = (0.7975f / (_e587 * sqrt(_e588)));
                let _e592 = transmission;
                let _e593 = nextT;
                let _e595 = visibility;
                let _e597 = radial;
                let _e599 = radial;
                let _e601 = phase;
                let _e603 = shaft;
                shaft = (_e603 + (((((_e592 - _e593) * _e595) * _e597) * _e599) * _e601));
            }
            let _e605 = nextT;
            transmission = _e605;
            continue;
        } else {
            break;
        }
        continuing {
            let _e606 = i;
            i = (_e606 + 1i);
        }
    }
    let _e608 = transmission;
    let _e609 = scatter;
    let _e610 = shaft;
    return vec3<f32>(_e608, _e609, _e610);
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
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var sampledColor1_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_18: f32;
    var param_19: vec4<f32>;
    var phi_1142_: bool;

    let _e177 = unnamed.fogEyeT[3u];
    if (_e177 > 0f) {
        let _e179 = fog_tex_coord_1;
        let _e181 = unnamed.fogEyeT;
        let _e185 = unnamed.fogEyeT;
        param_2 = _e185.xyz;
        param_3 = (_e179 - _e181.xyz);
        let _e188 = unnamed.fogDistanceVector;
        param_4 = _e188;
        let _e190 = unnamed.fogDepthVector;
        param_5 = _e190;
        let _e193 = unnamed.fogEyeT[3u];
        param_6 = _e193;
        let _e195 = unnamed.fogLamp;
        param_7 = _e195;
        let _e197 = unnamed.fogMaskA;
        param_8 = _e197;
        let _e199 = unnamed.fogMaskB;
        param_9 = _e199;
        let _e200 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e200;
        let _e202 = transfer[0u];
        opacity = (1f - _e202);
        let _e205 = unnamed.fogColor;
        let _e208 = transfer[1u];
        let _e211 = unnamed.fogRgb;
        let _e214 = transfer[2u];
        let _e217 = opacity;
        let _e220 = (((_e205.xyz * _e208) + (_e211.xyz * _e214)) / vec3(max(_e217, 0.000001f)));
        let _e221 = opacity;
        let _e224 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e220.x, _e220.y, _e220.z, (_e221 * _e224));
    } else {
        let _e233 = unnamed.packed_indices[0i][3u];
        let _e239 = unnamed.packed_indices[0i][3u];
        let _e244 = fog_tex_coord_1;
        let _e246 = textureSample(wired_bindless_images[(_e233 & 4095u)], wired_bindless_samplers[((_e239 >> bitcast<u32>(12i)) & 255u)], _e244.xy);
        let _e248 = unnamed.fogColor;
        fog = (_e246 * _e248);
    }
    let _e250 = frag_color0In_1;
    param_10 = _e250.xyz;
    let _e252 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e254 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e252.x, _e252.y, _e252.z, _e254);
    let _e259 = frag_color1In_1;
    param_11 = _e259.xyz;
    let _e261 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e263 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e261.x, _e261.y, _e261.z, _e263);
    param_12 = 0u;
    let _e268 = frag_tex_coord0_1;
    param_13 = _e268;
    param_14 = 0i;
    let _e269 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e269;
    param_15 = 1u;
    let _e270 = frag_tex_coord1_1;
    param_16 = _e270;
    param_17 = 1i;
    let _e271 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor1_ = _e271;
    let _e272 = sampledColor0_;
    let _e273 = frag_color0_;
    color0_ = (_e272 * _e273);
    if override_type_6_2 {
        let _e275 = sampledColor1_;
        let _e276 = frag_color1_;
        color1_ = (_e275 * _e276);
        let _e278 = color0_;
        let _e280 = color1_;
        let _e282 = (_e278.xyz + _e280.xyz);
        let _e284 = color0_[3u];
        let _e286 = color1_[3u];
        base = vec4<f32>(_e282.x, _e282.y, _e282.z, (_e284 * _e286));
    } else {
        if override_type_6_3 {
            let _e292 = sampledColor1_;
            let _e293 = frag_color1_;
            color1_1 = (_e292 * _e293);
            let _e296 = color0_[3u];
            let _e297 = color0_;
            color0_ = (_e297 * _e296);
            let _e300 = color1_1[3u];
            let _e301 = color1_1;
            color1_1 = (_e301 * _e300);
            let _e303 = color0_;
            let _e305 = color1_1;
            let _e307 = (_e303.xyz + _e305.xyz);
            let _e309 = color0_[3u];
            let _e311 = color1_1[3u];
            base = vec4<f32>(_e307.x, _e307.y, _e307.z, (_e309 * _e311));
        } else {
            if override_type_6_4 {
                let _e317 = sampledColor1_;
                let _e318 = frag_color1_;
                color1_2 = (_e317 * _e318);
                let _e321 = color0_[3u];
                let _e323 = color0_;
                color0_ = (_e323 * (1f - _e321));
                let _e326 = color1_2[3u];
                let _e328 = color1_2;
                color1_2 = (_e328 * (1f - _e326));
                let _e330 = color0_;
                let _e332 = color1_2;
                let _e334 = (_e330.xyz + _e332.xyz);
                let _e336 = color0_[3u];
                let _e338 = color1_2[3u];
                base = vec4<f32>(_e334.x, _e334.y, _e334.z, (_e336 * _e338));
            } else {
                if override_type_6_5 {
                    let _e344 = sampledColor1_;
                    let _e345 = frag_color1_;
                    color1_3 = (_e344 * _e345);
                    let _e347 = color0_;
                    let _e348 = color1_3;
                    let _e350 = color1_3[3u];
                    base = mix(_e347, _e348, vec4(_e350));
                } else {
                    if override_type_6_6 {
                        let _e353 = sampledColor1_;
                        let _e354 = frag_color1_;
                        color1_4 = (_e353 * _e354);
                        let _e356 = color1_4;
                        let _e357 = color0_;
                        let _e359 = color1_4[3u];
                        base = mix(_e356, _e357, vec4(_e359));
                    } else {
                        if override_type_6_7 {
                            let _e362 = sampledColor1_;
                            let _e363 = frag_color1_;
                            color1_5 = (_e362 * _e363);
                            let _e365 = color1_5;
                            let _e367 = color1_5[3u];
                            let _e370 = color0_;
                            base = ((_e365 + vec4(_e367)) * _e370);
                        } else {
                            let _e372 = sampledColor1_;
                            let _e373 = frag_color1_;
                            color1_6 = (_e372 * _e373);
                            let _e375 = color0_;
                            let _e377 = color1_6;
                            let _e379 = (_e375.xyz * _e377.xyz);
                            base[0u] = _e379.x;
                            base[1u] = _e379.y;
                            base[2u] = _e379.z;
                            let _e387 = color0_[3u];
                            let _e389 = color1_6[3u];
                            base[3u] = (_e387 * _e389);
                        }
                    }
                }
            }
        }
    }
    phi_1142_ = override_type_6_8;
    if override_type_6_8 {
        let _e393 = unnamed.worldLightParams;
        phi_1142_ = any((_e393.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e398 = phi_1142_;
    if _e398 {
        let _e401 = unnamed.worldLightParams[1u];
        wetness = clamp(_e401, 0f, 1f);
        let _e405 = unnamed.worldLightParams[2u];
        frost = clamp(_e405, 0f, 1f);
        let _e407 = base;
        luminance = dot(_e407.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e410 = wetness;
        let _e412 = base;
        let _e414 = (_e412.xyz * mix(1f, 0.82f, _e410));
        base[0u] = _e414.x;
        base[1u] = _e414.y;
        base[2u] = _e414.z;
        let _e421 = base;
        let _e423 = luminance;
        let _e425 = luminance;
        let _e427 = luminance;
        let _e429 = frost;
        let _e432 = mix(_e421.xyz, vec3<f32>((_e423 * 0.88f), (_e425 * 0.94f), _e427), vec3((_e429 * 0.55f)));
        base[0u] = _e432.x;
        base[1u] = _e432.y;
        base[2u] = _e432.z;
    }
    let _e441 = unnamed.materialFactors[0u];
    if (_e441 >= 0f) {
        let _e444 = unnamed.materialBaseColor;
        let _e445 = base;
        base = (_e445 * _e444);
    }
    let _e447 = color0_;
    let _e450 = unnamed.emissionRadiance;
    let _e453 = base;
    let _e455 = (_e453.xyz + (_e447.xyz * _e450.xyz));
    base[0u] = _e455.x;
    base[1u] = _e455.y;
    base[2u] = _e455.z;
    let _e462 = wired_advanced_fog_enabled_u0028_();
    if _e462 {
        let _e463 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e463;
        if override_type_6_9 {
            let _e464 = fogAmount;
            let _e466 = base;
            let _e468 = (_e466.xyz * (1f - _e464));
            base[0u] = _e468.x;
            base[1u] = _e468.y;
            base[2u] = _e468.z;
        } else {
            if override_type_6_10 {
                let _e475 = fogAmount;
                let _e477 = base;
                base = (_e477 * (1f - _e475));
            } else {
                if override_type_6_11 {
                    let _e479 = fogAmount;
                    let _e482 = base[3u];
                    base[3u] = (_e482 * (1f - _e479));
                } else {
                    let _e485 = base;
                    let _e488 = unnamed.advancedFogColorDensity;
                    let _e490 = fogAmount;
                    let _e492 = mix(_e485.xyz, _e488.xyz, vec3(_e490));
                    base[0u] = _e492.x;
                    base[1u] = _e492.y;
                    base[2u] = _e492.z;
                }
            }
        }
    } else {
        if override_type_6_12 {
            let _e499 = base;
            let _e502 = fog[3u];
            let _e504 = (_e499.xyz * (1f - _e502));
            base[0u] = _e504.x;
            base[1u] = _e504.y;
            base[2u] = _e504.z;
        } else {
            if override_type_6_13 {
                let _e511 = base;
                let _e513 = fog[3u];
                base = (_e511 * (1f - _e513));
            } else {
                if override_type_6_14 {
                    let _e517 = base[3u];
                    let _e519 = fog[3u];
                    base[3u] = (_e517 * (1f - _e519));
                } else {
                    let _e523 = base;
                    let _e524 = fog;
                    let _e526 = fog[3u];
                    base = mix(_e523, _e524, vec4(_e526));
                }
            }
        }
    }
    if override_type_6_15 {
        let _e530 = base[3u];
        if (_e530 == 0f) {
            discard;
        }
    } else {
        if override_type_6_16 {
            let _e532 = base;
            let _e534 = base;
            if (dot(_e532.xyz, _e534.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e538 = base;
    out_color = _e538;
    param_18 = 1f;
    let _e539 = base;
    param_19 = _e539;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_18), (&param_19));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
