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

@id(0) override alpha_test_func: i32 = 0i;
override override_type_6_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_6_1: bool = (alpha_test_func == 2i);
override override_type_6_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_6_3: bool = (alpha_test_func == 1i);
override override_type_6_4: bool = (alpha_test_func == 2i);
override override_type_6_5: bool = (alpha_test_func == 3i);
override override_type_6_6: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_7: bool = (acff == 1i);
override override_type_6_8: bool = (acff == 2i);
override override_type_6_9: bool = (acff == 3i);
override override_type_6_10: bool = (acff == 1i);
override override_type_6_11: bool = (acff == 2i);
override override_type_6_12: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_13: bool = (discard_mode == 1i);
override override_type_6_14: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> modelPosition_1: vec3<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e141 = (*sceneColor)[0u];
    let _e143 = (*sceneColor)[1u];
    let _e145 = (*sceneColor)[2u];
    let _e150 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e141, max(_e143, _e145)), 0f, 1f), 0f, 0f, clamp(_e150, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e143 = (*alpha);
        let _e146 = span;
        return clamp((abs((_e143 - alpha_test_value)) / _e146), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e149 = (*alpha);
            return clamp(((alpha_test_value - _e149) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e154 = (*alpha);
                return clamp(((_e154 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e141 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e141 + 0.5f));
    let _e146 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e148 = fogType;
    let _e151 = fogType;
    return (((_e146 > 0.5f) && (_e148 >= 1i)) && (_e151 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e141 = wired_advanced_fog_enabled_u0028_();
    if !(_e141) {
        return 0f;
    }
    let _e144 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e144, 0.000001f));
    let _e149 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e149 + 0.5f));
    let _e152 = fogType_1;
    if (_e152 == 1i) {
        let _e156 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e156 <= 0f) {
            return 0f;
        }
        let _e158 = viewDepth;
        let _e161 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e158 / _e161), 0f, 1f);
    }
    let _e166 = unnamed.advancedFogColorDensity[3u];
    let _e168 = viewDepth;
    opticalDepth = (max(_e166, 0f) * _e168);
    let _e170 = fogType_1;
    if (_e170 == 2i) {
        let _e172 = opticalDepth;
        return clamp((1f - exp(-(_e172))), 0f, 1f);
    }
    let _e177 = opticalDepth;
    let _e178 = opticalDepth;
    return clamp((1f - exp(-((_e177 * _e178)))), 0f, 1f);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e146 = (*position);
    let _e147 = (*anchor);
    delta = (_e146 - _e147.xyz);
    let _e150 = (*axis);
    let _e151 = (*normal);
    facing = max(dot(_e150, _e151), 0f);
    let _e154 = facing;
    let _e155 = delta;
    let _e156 = delta;
    let _e159 = (*anchor)[3u];
    w = (_e154 / (1f + (dot(_e155, _e156) * _e159)));
    let _e163 = (*irradiance);
    let _e168 = w;
    let _e169 = w;
    return (vec4<f32>(_e163.x, _e163.y, _e163.z, 1f) * (_e168 * _e169));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e141 = (*rgb);
    let _e144 = unnamed.worldLightParams[0u];
    boosted = (_e141 * _e144);
    let _e147 = boosted[0u];
    let _e149 = boosted[1u];
    let _e151 = boosted[2u];
    peak = max(_e147, max(_e149, _e151));
    let _e154 = peak;
    if (_e154 > 1f) {
        let _e156 = peak;
        let _e157 = boosted;
        boosted = (_e157 / vec3(_e156));
    }
    let _e160 = boosted;
    return _e160;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e142 = (*c);
    (*c) = max(_e142, vec3<f32>(0f, 0f, 0f));
    let _e144 = (*c);
    cutoff = (_e144 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e146 = (*c);
    lo = (_e146 / vec3(12.92f));
    let _e149 = (*c);
    hi = pow(((_e149 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e154 = hi;
    let _e155 = lo;
    let _e156 = cutoff;
    return mix(_e154, _e155, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e156));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e144 = (*role);
    let _e146 = (*role);
    let _e151 = unnamed.packed_indices[(_e144 / 4u)][(_e146 % 4u)];
    let _e154 = (*role);
    let _e156 = (*role);
    let _e161 = unnamed.packed_indices[(_e154 / 4u)][(_e156 % 4u)];
    let _e166 = (*uv);
    let _e167 = textureSample(wired_bindless_images[(_e151 & 4095u)], wired_bindless_samplers[((_e161 >> bitcast<u32>(12i)) & 255u)], _e166);
    c_1 = _e167;
    let _e168 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e168))) == 0i) {
        let _e173 = c_1;
        param = _e173.xyz;
        let _e175 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e175.x;
        c_1[1u] = _e175.y;
        c_1[2u] = _e175.z;
    }
    let _e182 = (*slot);
    if (lightmap_slot == (_e182 + 1i)) {
        let _e185 = c_1;
        param_1 = _e185.xyz;
        let _e187 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e187.x;
        c_1[1u] = _e187.y;
        c_1[2u] = _e187.z;
    }
    let _e194 = c_1;
    return _e194;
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
    var w_1: vec3<f32>;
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
    var phi_754_: bool;

    let _e206 = (*lower);
    lo_1 = _e206.xyz;
    let _e208 = (*upper);
    hi_1 = _e208.xyz;
    let _e210 = (*ray);
    let _e213 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e210)) / max(abs(_e213), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e217 = lo_1;
    let _e218 = (*eye);
    let _e220 = inv;
    a = ((_e217 - _e218) * _e220);
    let _e222 = hi_1;
    let _e223 = (*eye);
    let _e225 = inv;
    b = ((_e222 - _e223) * _e225);
    let _e227 = a;
    let _e228 = b;
    nearT = min(_e227, _e228);
    let _e230 = a;
    let _e231 = b;
    farT = max(_e230, _e231);
    let _e234 = nearT[0u];
    let _e236 = nearT[1u];
    let _e238 = nearT[2u];
    enter = max(0f, max(_e234, max(_e236, _e238)));
    let _e243 = farT[0u];
    let _e245 = farT[1u];
    let _e247 = farT[2u];
    leave = min(1f, min(_e243, min(_e245, _e247)));
    let _e251 = leave;
    let _e252 = enter;
    if (_e251 <= _e252) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e255 = (*lower)[3u];
    let _e257 = scale;
    p = floor((vec4(_e255) / _e257));
    let _e261 = (*upper)[3u];
    let _e263 = scale;
    q = floor((vec4(_e261) / _e263));
    let _e266 = p;
    let _e267 = p;
    p = ((_e266 - (floor((_e267 / vec4(64f))) * 64f)) / vec4(63f));
    let _e275 = q;
    let _e276 = q;
    q = ((_e275 - (floor((_e276 / vec4(64f))) * 64f)) / vec4(63f));
    let _e284 = hi_1;
    let _e285 = lo_1;
    extent = ((_e284 - _e285) + vec3<f32>(0f, 0f, 128f));
    let _e288 = lo_1;
    let _e289 = p;
    let _e291 = extent;
    lightA = (_e288 + (_e289.xyz * _e291));
    let _e294 = lo_1;
    let _e295 = q;
    let _e297 = extent;
    lightB = (_e294 + (_e295.xyz * _e297));
    let _e301 = hi_1[2u];
    let _e303 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e301 - _e303) * 0.4f)));
    let _e308 = (*ray);
    distanceToSurface = max(length(_e308), 0.0001f);
    let _e311 = (*ray);
    let _e312 = distanceToSurface;
    direction = (_e311 / vec3(_e312));
    let _e315 = leave;
    let _e316 = enter;
    strideT = ((_e315 - _e316) * 0.25f);
    let _e319 = distanceToSurface;
    let _e320 = strideT;
    let _e322 = (*extinction);
    stepStops = ((_e319 * _e320) * _e322);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e324 = lo_1;
    let _e325 = (*lamp);
    let _e328 = (*lamp)[3u];
    gridLo = max(_e324, (_e325.xyz - vec3(_e328)));
    let _e332 = hi_1;
    let _e333 = (*lamp);
    let _e336 = (*lamp)[3u];
    gridHi = min(_e332, (_e333.xyz + vec3(_e336)));
    let _e340 = gridHi;
    let _e341 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e340 - _e341), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e345 = i;
        if (_e345 < 4i) {
            let _e347 = (*eye);
            let _e348 = (*ray);
            let _e349 = enter;
            let _e350 = i;
            let _e353 = strideT;
            pos = (_e347 + (_e348 * (_e349 + ((f32(_e350) + 0.5f) * _e353))));
            let _e359 = hi_1[2u];
            let _e361 = pos[2u];
            height = max((_e359 - _e361), 0f);
            let _e364 = pos;
            fold = sin(dot(_e364, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e367 = fold;
            let _e368 = pos;
            let _e370 = fold;
            strata = (_e367 * sin((dot(_e368, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e370)));
            let _e374 = height;
            let _e375 = strata;
            layer = max(0f, (_e374 * (1f + (0.32f * _e375))));
            let _e380 = edge;
            let _e381 = layer;
            let _e383 = height;
            let _e389 = strata;
            density = ((smoothstep(0f, _e380, _e381) * (0.78f + (0.42f * min((_e383 / 64f), 1f)))) * (1f + (0.22f * _e389)));
            let _e393 = transmission;
            let _e394 = stepStops;
            let _e396 = density;
            nextT = (_e393 * exp2((-(_e394) * _e396)));
            let _e400 = lightA;
            let _e401 = pos;
            da = (_e400 - _e401);
            let _e403 = lightB;
            let _e404 = pos;
            db = (_e403 - _e404);
            let _e406 = da;
            let _e407 = da;
            fallA = (16384f / (16384f + dot(_e406, _e407)));
            let _e411 = db;
            let _e412 = db;
            fallB = (16384f / (16384f + dot(_e411, _e412)));
            let _e417 = p[3u];
            let _e418 = fallA;
            let _e420 = direction;
            let _e421 = da;
            let _e424 = fallA;
            let _e431 = q[3u];
            let _e432 = fallB;
            let _e434 = direction;
            let _e435 = db;
            let _e438 = fallB;
            direct = (((_e417 * _e418) * (1f + (((0.65f * dot(_e420, _e421)) * sqrt(_e424)) / 128f))) + ((_e431 * _e432) * (1f + (((0.65f * dot(_e434, _e435)) * sqrt(_e438)) / 128f))));
            let _e446 = p[3u];
            let _e448 = q[3u];
            let _e452 = direct;
            source = ((1f - (0.12f * max(_e446, _e448))) + (1.1f * _e452));
            let _e455 = transmission;
            let _e456 = nextT;
            let _e458 = source;
            let _e460 = scatter;
            scatter = (_e460 + ((_e455 - _e456) * _e458));
            let _e462 = (*lamp);
            let _e464 = pos;
            toLamp = (_e462.xyz - _e464);
            let _e466 = toLamp;
            let _e467 = toLamp;
            d2_ = dot(_e466, _e467);
            let _e470 = (*lamp)[3u];
            let _e471 = (_e470 > 0f);
            phi_754_ = _e471;
            if _e471 {
                let _e472 = d2_;
                let _e474 = (*lamp)[3u];
                let _e476 = (*lamp)[3u];
                phi_754_ = (_e472 < (_e474 * _e476));
            }
            let _e480 = phi_754_;
            if _e480 {
                let _e481 = pos;
                let _e482 = gridLo;
                let _e484 = gridScale;
                uv_1 = clamp((((_e481 - _e482) * _e484) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e488 = uv_1;
                cell = min(floor(_e488), vec3<f32>(6f, 6f, 1f));
                let _e491 = uv_1;
                let _e492 = cell;
                w_1 = (_e491 - _e492);
                let _e495 = cell[0u];
                x = i32(_e495);
                let _e497 = x;
                if (_e497 < 4i) {
                    let _e499 = x;
                    let _e502 = (*maskA)[(_e499 & 3i)];
                    local = _e502;
                } else {
                    let _e503 = x;
                    let _e506 = (*maskB)[(_e503 & 3i)];
                    local = _e506;
                }
                let _e507 = local;
                a0_ = _e507;
                let _e508 = x;
                if (_e508 < 3i) {
                    let _e510 = x;
                    let _e514 = (*maskA)[((_e510 + 1i) & 3i)];
                    local_1 = _e514;
                } else {
                    let _e515 = x;
                    let _e519 = (*maskB)[((_e515 + 1i) & 3i)];
                    local_1 = _e519;
                }
                let _e520 = local_1;
                a1_ = _e520;
                let _e521 = a0_;
                let _e522 = a1_;
                let _e523 = a0_;
                let _e524 = a1_;
                let _e527 = cell[1u];
                let _e530 = cell[2u];
                packedBits = ((vec4<f32>(_e521, _e522, _e523, _e524) * exp2((-(_e527) - (8f * _e530)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e536 = packedBits;
                bits = floor(_e536);
                let _e538 = bits;
                shifted = floor((_e538 * 0.5f));
                let _e541 = bits;
                let _e542 = shifted;
                let _e545 = shifted;
                let _e546 = shifted;
                let _e552 = w_1[1u];
                vis = mix((_e541 - (_e542 * 2f)), (_e545 - (floor((_e546 * 0.5f)) * 2f)), vec4(_e552));
                let _e555 = vis;
                let _e557 = vis;
                let _e560 = w_1[0u];
                slices = mix(_e555.xz, _e557.yw, vec2(_e560));
                let _e564 = slices[0u];
                let _e566 = slices[1u];
                let _e568 = w_1[2u];
                visibility = mix(_e564, _e566, _e568);
                let _e570 = d2_;
                let _e572 = (*lamp)[3u];
                let _e574 = (*lamp)[3u];
                radial = (1f - (_e570 / (_e572 * _e574)));
                let _e578 = direction;
                let _e579 = toLamp;
                let _e581 = d2_;
                mu = (dot(_e578, _e579) / sqrt((_e581 + 64f)));
                let _e585 = mu;
                denom = (1.2025f - (0.9f * _e585));
                let _e588 = denom;
                let _e589 = denom;
                phase = (0.7975f / (_e588 * sqrt(_e589)));
                let _e593 = transmission;
                let _e594 = nextT;
                let _e596 = visibility;
                let _e598 = radial;
                let _e600 = radial;
                let _e602 = phase;
                let _e604 = shaft;
                shaft = (_e604 + (((((_e593 - _e594) * _e596) * _e598) * _e600) * _e602));
            }
            let _e606 = nextT;
            transmission = _e606;
            continue;
        } else {
            break;
        }
        continuing {
            let _e607 = i;
            i = (_e607 + 1i);
        }
    }
    let _e609 = transmission;
    let _e610 = scatter;
    let _e611 = shaft;
    return vec3<f32>(_e609, _e610, _e611);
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
    var basis: mat3x3<f32>;
    var position_1: vec3<f32>;
    var n: vec3<f32>;
    var gi: vec4<f32>;
    var i_1: i32;
    var param_14: vec4<f32>;
    var param_15: vec3<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec3<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_19: f32;
    var param_20: f32;
    var param_21: vec4<f32>;
    var phi_1209_: bool;

    let _e176 = unnamed.fogEyeT[3u];
    if (_e176 > 0f) {
        let _e178 = fog_tex_coord_1;
        let _e180 = unnamed.fogEyeT;
        let _e184 = unnamed.fogEyeT;
        param_2 = _e184.xyz;
        param_3 = (_e178 - _e180.xyz);
        let _e187 = unnamed.fogDistanceVector;
        param_4 = _e187;
        let _e189 = unnamed.fogDepthVector;
        param_5 = _e189;
        let _e192 = unnamed.fogEyeT[3u];
        param_6 = _e192;
        let _e194 = unnamed.fogLamp;
        param_7 = _e194;
        let _e196 = unnamed.fogMaskA;
        param_8 = _e196;
        let _e198 = unnamed.fogMaskB;
        param_9 = _e198;
        let _e199 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e199;
        let _e201 = transfer[0u];
        opacity = (1f - _e201);
        let _e204 = unnamed.fogColor;
        let _e207 = transfer[1u];
        let _e210 = unnamed.fogRgb;
        let _e213 = transfer[2u];
        let _e216 = opacity;
        let _e219 = (((_e204.xyz * _e207) + (_e210.xyz * _e213)) / vec3(max(_e216, 0.000001f)));
        let _e220 = opacity;
        let _e223 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e219.x, _e219.y, _e219.z, (_e220 * _e223));
    } else {
        let _e232 = unnamed.packed_indices[0i][3u];
        let _e238 = unnamed.packed_indices[0i][3u];
        let _e243 = fog_tex_coord_1;
        let _e245 = textureSample(wired_bindless_images[(_e232 & 4095u)], wired_bindless_samplers[((_e238 >> bitcast<u32>(12i)) & 255u)], _e243.xy);
        let _e247 = unnamed.fogColor;
        fog = (_e245 * _e247);
    }
    let _e249 = frag_color0In_1;
    param_10 = _e249.xyz;
    let _e251 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e253 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e251.x, _e251.y, _e251.z, _e253);
    param_11 = 0u;
    let _e258 = frag_tex_coord0_1;
    param_12 = _e258;
    param_13 = 0i;
    let _e259 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e259;
    let _e260 = sampledColor0_;
    let _e261 = frag_color0_;
    color0_ = (_e260 * _e261);
    let _e265 = unnamed.emissionRadiance[3u];
    if (_e265 == 1f) {
        let _e269 = unnamed._pad_to_fog_light[13i];
        let _e270 = _e269.xyz;
        let _e273 = unnamed._pad_to_fog_light[14i];
        let _e274 = _e273.xyz;
        let _e277 = unnamed._pad_to_fog_light[15i];
        let _e278 = _e277.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e270.x, _e270.y, _e270.z), vec3<f32>(_e274.x, _e274.y, _e274.z), vec3<f32>(_e278.x, _e278.y, _e278.z));
        let _e292 = basis;
        let _e293 = modelPosition_1;
        position_1 = (_e292 * _e293);
        let _e295 = position_1;
        let _e296 = dpdx(_e295);
        let _e297 = position_1;
        let _e298 = dpdy(_e297);
        n = cross(_e296, _e298);
        let _e300 = n;
        let _e301 = n;
        let _e305 = n;
        n = (_e305 * inverseSqrt(max(dot(_e300, _e301), 0.00000000000000000001f)));
        let _e307 = n;
        let _e310 = unnamed._pad_to_fog_light[16i];
        let _e312 = position_1;
        if (dot(_e307, (_e310.xyz - _e312)) < 0f) {
            let _e316 = n;
            n = -(_e316);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i_1 = 1i;
        loop {
            let _e318 = i_1;
            if (_e318 < 13i) {
                let _e320 = i_1;
                let _e324 = unnamed._pad_to_fog_light[_e320][3u];
                if (_e324 <= 0f) {
                    break;
                }
                let _e326 = i_1;
                let _e327 = i_1;
                let _e329 = i_1;
                let _e333 = unnamed._pad_to_fog_light[_e326];
                param_14 = _e333;
                let _e336 = unnamed._pad_to_fog_light[(_e327 + 1i)];
                param_15 = _e336.xyz;
                let _e340 = unnamed._pad_to_fog_light[(_e329 + 2i)];
                param_16 = _e340.xyz;
                let _e342 = position_1;
                param_17 = _e342;
                let _e343 = n;
                param_18 = _e343;
                let _e344 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_14), (&param_15), (&param_16), (&param_17), (&param_18));
                let _e345 = gi;
                gi = (_e345 + _e344);
                continue;
            } else {
                break;
            }
            continuing {
                let _e347 = i_1;
                i_1 = (_e347 + 3i);
            }
        }
        let _e349 = sampledColor0_;
        let _e351 = gi;
        let _e355 = gi[3u];
        let _e359 = color0_;
        let _e361 = (_e359.xyz + ((_e349.xyz * _e351.xyz) / vec3(max(1f, _e355))));
        color0_[0u] = _e361.x;
        color0_[1u] = _e361.y;
        color0_[2u] = _e361.z;
    }
    let _e368 = color0_;
    base = _e368;
    if override_type_6_3 {
        let _e370 = color0_[3u];
        if (_e370 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e373 = color0_[3u];
            if (_e373 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e376 = color0_[3u];
                if (_e376 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e378 = color0_;
    base = _e378;
    phi_1209_ = override_type_6_6;
    if override_type_6_6 {
        let _e380 = unnamed.worldLightParams;
        phi_1209_ = any((_e380.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e385 = phi_1209_;
    if _e385 {
        let _e388 = unnamed.worldLightParams[1u];
        wetness = clamp(_e388, 0f, 1f);
        let _e392 = unnamed.worldLightParams[2u];
        frost = clamp(_e392, 0f, 1f);
        let _e394 = base;
        luminance = dot(_e394.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e397 = wetness;
        let _e399 = base;
        let _e401 = (_e399.xyz * mix(1f, 0.82f, _e397));
        base[0u] = _e401.x;
        base[1u] = _e401.y;
        base[2u] = _e401.z;
        let _e408 = base;
        let _e410 = luminance;
        let _e412 = luminance;
        let _e414 = luminance;
        let _e416 = frost;
        let _e419 = mix(_e408.xyz, vec3<f32>((_e410 * 0.88f), (_e412 * 0.94f), _e414), vec3((_e416 * 0.55f)));
        base[0u] = _e419.x;
        base[1u] = _e419.y;
        base[2u] = _e419.z;
    }
    let _e428 = unnamed.materialFactors[0u];
    if (_e428 >= 0f) {
        let _e431 = unnamed.materialBaseColor;
        let _e432 = base;
        base = (_e432 * _e431);
    }
    let _e434 = color0_;
    let _e437 = unnamed.emissionRadiance;
    let _e440 = base;
    let _e442 = (_e440.xyz + (_e434.xyz * _e437.xyz));
    base[0u] = _e442.x;
    base[1u] = _e442.y;
    base[2u] = _e442.z;
    let _e449 = wired_advanced_fog_enabled_u0028_();
    if _e449 {
        let _e450 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e450;
        if override_type_6_7 {
            let _e451 = fogAmount;
            let _e453 = base;
            let _e455 = (_e453.xyz * (1f - _e451));
            base[0u] = _e455.x;
            base[1u] = _e455.y;
            base[2u] = _e455.z;
        } else {
            if override_type_6_8 {
                let _e462 = fogAmount;
                let _e464 = base;
                base = (_e464 * (1f - _e462));
            } else {
                if override_type_6_9 {
                    let _e466 = fogAmount;
                    let _e469 = base[3u];
                    base[3u] = (_e469 * (1f - _e466));
                } else {
                    let _e472 = base;
                    let _e475 = unnamed.advancedFogColorDensity;
                    let _e477 = fogAmount;
                    let _e479 = mix(_e472.xyz, _e475.xyz, vec3(_e477));
                    base[0u] = _e479.x;
                    base[1u] = _e479.y;
                    base[2u] = _e479.z;
                }
            }
        }
    } else {
        if override_type_6_10 {
            let _e486 = base;
            let _e489 = fog[3u];
            let _e491 = (_e486.xyz * (1f - _e489));
            base[0u] = _e491.x;
            base[1u] = _e491.y;
            base[2u] = _e491.z;
        } else {
            if override_type_6_11 {
                let _e498 = base;
                let _e500 = fog[3u];
                base = (_e498 * (1f - _e500));
            } else {
                if override_type_6_12 {
                    let _e504 = base[3u];
                    let _e506 = fog[3u];
                    base[3u] = (_e504 * (1f - _e506));
                } else {
                    let _e510 = base;
                    let _e511 = fog;
                    let _e513 = fog[3u];
                    base = mix(_e510, _e511, vec4(_e513));
                }
            }
        }
    }
    if override_type_6_13 {
        let _e517 = base[3u];
        if (_e517 == 0f) {
            discard;
        }
    } else {
        if override_type_6_14 {
            let _e519 = base;
            let _e521 = base;
            if (dot(_e519.xyz, _e521.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e525 = base;
    out_color = _e525;
    let _e527 = color0_[3u];
    param_19 = _e527;
    let _e528 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_19));
    param_20 = _e528;
    let _e529 = base;
    param_21 = _e529;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
