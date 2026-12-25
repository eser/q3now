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
override override_type_5_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_5_1: bool = (alpha_test_func == 2i);
override override_type_5_2: bool = (alpha_test_func == 3i);
override override_type_5_3: bool = (lightmap_slot != 0i);
override override_type_5_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_5_5: bool = (acff == 1i);
override override_type_5_6: bool = (acff == 2i);
override override_type_5_7: bool = (acff == 3i);
override override_type_5_8: bool = (acff == 1i);
override override_type_5_9: bool = (acff == 2i);
override override_type_5_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_11: bool = (discard_mode == 1i);
override override_type_5_12: bool = (discard_mode == 2i);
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
var<private> modelPosition_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e150 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e150 + 0.5f));
    let _e155 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e157 = fogType;
    let _e160 = fogType;
    return (((_e155 > 0.5f) && (_e157 >= 1i)) && (_e160 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e150 = wired_advanced_fog_enabled_u0028_();
    if !(_e150) {
        return 0f;
    }
    let _e153 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e153, 0.000001f));
    let _e158 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e158 + 0.5f));
    let _e161 = fogType_1;
    if (_e161 == 1i) {
        let _e165 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e165 <= 0f) {
            return 0f;
        }
        let _e167 = viewDepth;
        let _e170 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e167 / _e170), 0f, 1f);
    }
    let _e175 = unnamed.advancedFogColorDensity[3u];
    let _e177 = viewDepth;
    opticalDepth = (max(_e175, 0f) * _e177);
    let _e179 = fogType_1;
    if (_e179 == 2i) {
        let _e181 = opticalDepth;
        return clamp((1f - exp(-(_e181))), 0f, 1f);
    }
    let _e186 = opticalDepth;
    let _e187 = opticalDepth;
    return clamp((1f - exp(-((_e186 * _e187)))), 0f, 1f);
}

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e160 = (*hist)[1u];
    let _e161 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e160 * _e161) - 1f))));
    let _e168 = (*hist)[0u];
    raw = clamp(_e168, 0f, 1f);
    let _e170 = raw;
    let _e171 = raw;
    let _e175 = confidence;
    v = mix(1f, (_e170 * (0.35f + (0.65f * _e171))), _e175);
    let _e177 = (*tint);
    c = clamp(_e177, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e179 = c;
    let _e182 = v;
    let _e184 = c;
    let _e188 = v;
    let _e190 = c;
    let _e194 = v;
    bounce = (((((((((_e179 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e182) - (_e184 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e188) + (_e190 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e194);
    let _e196 = (*baked);
    light = dot(_e196, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e198 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e198)));
    let _e202 = weight;
    let _e204 = v;
    let _e206 = v;
    gain = (1f - (((0.72f * _e202) * _e204) * (1f - _e206)));
    let _e210 = gain;
    let _e211 = bounce;
    let _e212 = v;
    let _e215 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e211, vec3(_e212), vec3<f32>(1f, 1f, 1f)), vec3(_e215)) * _e210);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e155 = (*position);
    let _e156 = (*anchor);
    delta = (_e155 - _e156.xyz);
    let _e159 = (*axis);
    let _e160 = (*normal);
    facing = max(dot(_e159, _e160), 0f);
    let _e163 = facing;
    let _e164 = delta;
    let _e165 = delta;
    let _e168 = (*anchor)[3u];
    w = (_e163 / (1f + (dot(_e164, _e165) * _e168)));
    let _e172 = (*irradiance);
    let _e177 = w;
    let _e178 = w;
    return (vec4<f32>(_e172.x, _e172.y, _e172.z, 1f) * (_e177 * _e178));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e150 = (*rgb);
    let _e153 = unnamed.worldLightParams[0u];
    boosted = (_e150 * _e153);
    let _e156 = boosted[0u];
    let _e158 = boosted[1u];
    let _e160 = boosted[2u];
    peak = max(_e156, max(_e158, _e160));
    let _e163 = peak;
    if (_e163 > 1f) {
        let _e165 = peak;
        let _e166 = boosted;
        boosted = (_e166 / vec3(_e165));
    }
    let _e169 = boosted;
    return _e169;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e151 = (*c_1);
    (*c_1) = max(_e151, vec3<f32>(0f, 0f, 0f));
    let _e153 = (*c_1);
    cutoff = (_e153 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e155 = (*c_1);
    lo = (_e155 / vec3(12.92f));
    let _e158 = (*c_1);
    hi = pow(((_e158 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e163 = hi;
    let _e164 = lo;
    let _e165 = cutoff;
    return mix(_e163, _e164, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e165));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e153 = (*role);
    let _e155 = (*role);
    let _e160 = unnamed.packed_indices[(_e153 / 4u)][(_e155 % 4u)];
    let _e163 = (*role);
    let _e165 = (*role);
    let _e170 = unnamed.packed_indices[(_e163 / 4u)][(_e165 % 4u)];
    let _e175 = (*uv);
    let _e176 = textureSample(wired_bindless_images[(_e160 & 4095u)], wired_bindless_samplers[((_e170 >> bitcast<u32>(12i)) & 255u)], _e175);
    c_2 = _e176;
    let _e177 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e177))) == 0i) {
        let _e182 = c_2;
        param = _e182.xyz;
        let _e184 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e184.x;
        c_2[1u] = _e184.y;
        c_2[2u] = _e184.z;
    }
    let _e191 = (*slot);
    if (lightmap_slot == (_e191 + 1i)) {
        let _e194 = c_2;
        param_1 = _e194.xyz;
        let _e196 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e196.x;
        c_2[1u] = _e196.y;
        c_2[2u] = _e196.z;
    }
    let _e203 = c_2;
    return _e203;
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
    var phi_694_: bool;

    let _e215 = (*lower);
    lo_1 = _e215.xyz;
    let _e217 = (*upper);
    hi_1 = _e217.xyz;
    let _e219 = (*ray);
    let _e222 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e219)) / max(abs(_e222), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e226 = lo_1;
    let _e227 = (*eye);
    let _e229 = inv;
    a = ((_e226 - _e227) * _e229);
    let _e231 = hi_1;
    let _e232 = (*eye);
    let _e234 = inv;
    b = ((_e231 - _e232) * _e234);
    let _e236 = a;
    let _e237 = b;
    nearT = min(_e236, _e237);
    let _e239 = a;
    let _e240 = b;
    farT = max(_e239, _e240);
    let _e243 = nearT[0u];
    let _e245 = nearT[1u];
    let _e247 = nearT[2u];
    enter = max(0f, max(_e243, max(_e245, _e247)));
    let _e252 = farT[0u];
    let _e254 = farT[1u];
    let _e256 = farT[2u];
    leave = min(1f, min(_e252, min(_e254, _e256)));
    let _e260 = leave;
    let _e261 = enter;
    if (_e260 <= _e261) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e264 = (*lower)[3u];
    let _e266 = scale;
    p = floor((vec4(_e264) / _e266));
    let _e270 = (*upper)[3u];
    let _e272 = scale;
    q = floor((vec4(_e270) / _e272));
    let _e275 = p;
    let _e276 = p;
    p = ((_e275 - (floor((_e276 / vec4(64f))) * 64f)) / vec4(63f));
    let _e284 = q;
    let _e285 = q;
    q = ((_e284 - (floor((_e285 / vec4(64f))) * 64f)) / vec4(63f));
    let _e293 = hi_1;
    let _e294 = lo_1;
    extent = ((_e293 - _e294) + vec3<f32>(0f, 0f, 128f));
    let _e297 = lo_1;
    let _e298 = p;
    let _e300 = extent;
    lightA = (_e297 + (_e298.xyz * _e300));
    let _e303 = lo_1;
    let _e304 = q;
    let _e306 = extent;
    lightB = (_e303 + (_e304.xyz * _e306));
    let _e310 = hi_1[2u];
    let _e312 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e310 - _e312) * 0.4f)));
    let _e317 = (*ray);
    distanceToSurface = max(length(_e317), 0.0001f);
    let _e320 = (*ray);
    let _e321 = distanceToSurface;
    direction = (_e320 / vec3(_e321));
    let _e324 = leave;
    let _e325 = enter;
    strideT = ((_e324 - _e325) * 0.25f);
    let _e328 = distanceToSurface;
    let _e329 = strideT;
    let _e331 = (*extinction);
    stepStops = ((_e328 * _e329) * _e331);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e333 = lo_1;
    let _e334 = (*lamp);
    let _e337 = (*lamp)[3u];
    gridLo = max(_e333, (_e334.xyz - vec3(_e337)));
    let _e341 = hi_1;
    let _e342 = (*lamp);
    let _e345 = (*lamp)[3u];
    gridHi = min(_e341, (_e342.xyz + vec3(_e345)));
    let _e349 = gridHi;
    let _e350 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e349 - _e350), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e354 = i;
        if (_e354 < 4i) {
            let _e356 = (*eye);
            let _e357 = (*ray);
            let _e358 = enter;
            let _e359 = i;
            let _e362 = strideT;
            pos = (_e356 + (_e357 * (_e358 + ((f32(_e359) + 0.5f) * _e362))));
            let _e368 = hi_1[2u];
            let _e370 = pos[2u];
            height = max((_e368 - _e370), 0f);
            let _e373 = pos;
            fold = sin(dot(_e373, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e376 = fold;
            let _e377 = pos;
            let _e379 = fold;
            strata = (_e376 * sin((dot(_e377, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e379)));
            let _e383 = height;
            let _e384 = strata;
            layer = max(0f, (_e383 * (1f + (0.32f * _e384))));
            let _e389 = edge;
            let _e390 = layer;
            let _e392 = height;
            let _e398 = strata;
            density = ((smoothstep(0f, _e389, _e390) * (0.78f + (0.42f * min((_e392 / 64f), 1f)))) * (1f + (0.22f * _e398)));
            let _e402 = transmission;
            let _e403 = stepStops;
            let _e405 = density;
            nextT = (_e402 * exp2((-(_e403) * _e405)));
            let _e409 = lightA;
            let _e410 = pos;
            da = (_e409 - _e410);
            let _e412 = lightB;
            let _e413 = pos;
            db = (_e412 - _e413);
            let _e415 = da;
            let _e416 = da;
            fallA = (16384f / (16384f + dot(_e415, _e416)));
            let _e420 = db;
            let _e421 = db;
            fallB = (16384f / (16384f + dot(_e420, _e421)));
            let _e426 = p[3u];
            let _e427 = fallA;
            let _e429 = direction;
            let _e430 = da;
            let _e433 = fallA;
            let _e440 = q[3u];
            let _e441 = fallB;
            let _e443 = direction;
            let _e444 = db;
            let _e447 = fallB;
            direct = (((_e426 * _e427) * (1f + (((0.65f * dot(_e429, _e430)) * sqrt(_e433)) / 128f))) + ((_e440 * _e441) * (1f + (((0.65f * dot(_e443, _e444)) * sqrt(_e447)) / 128f))));
            let _e455 = p[3u];
            let _e457 = q[3u];
            let _e461 = direct;
            source = ((1f - (0.12f * max(_e455, _e457))) + (1.1f * _e461));
            let _e464 = transmission;
            let _e465 = nextT;
            let _e467 = source;
            let _e469 = scatter;
            scatter = (_e469 + ((_e464 - _e465) * _e467));
            let _e471 = (*lamp);
            let _e473 = pos;
            toLamp = (_e471.xyz - _e473);
            let _e475 = toLamp;
            let _e476 = toLamp;
            d2_ = dot(_e475, _e476);
            let _e479 = (*lamp)[3u];
            let _e480 = (_e479 > 0f);
            phi_694_ = _e480;
            if _e480 {
                let _e481 = d2_;
                let _e483 = (*lamp)[3u];
                let _e485 = (*lamp)[3u];
                phi_694_ = (_e481 < (_e483 * _e485));
            }
            let _e489 = phi_694_;
            if _e489 {
                let _e490 = pos;
                let _e491 = gridLo;
                let _e493 = gridScale;
                uv_1 = clamp((((_e490 - _e491) * _e493) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e497 = uv_1;
                cell = min(floor(_e497), vec3<f32>(6f, 6f, 1f));
                let _e500 = uv_1;
                let _e501 = cell;
                w_1 = (_e500 - _e501);
                let _e504 = cell[0u];
                x = i32(_e504);
                let _e506 = x;
                if (_e506 < 4i) {
                    let _e508 = x;
                    let _e511 = (*maskA)[(_e508 & 3i)];
                    local = _e511;
                } else {
                    let _e512 = x;
                    let _e515 = (*maskB)[(_e512 & 3i)];
                    local = _e515;
                }
                let _e516 = local;
                a0_ = _e516;
                let _e517 = x;
                if (_e517 < 3i) {
                    let _e519 = x;
                    let _e523 = (*maskA)[((_e519 + 1i) & 3i)];
                    local_1 = _e523;
                } else {
                    let _e524 = x;
                    let _e528 = (*maskB)[((_e524 + 1i) & 3i)];
                    local_1 = _e528;
                }
                let _e529 = local_1;
                a1_ = _e529;
                let _e530 = a0_;
                let _e531 = a1_;
                let _e532 = a0_;
                let _e533 = a1_;
                let _e536 = cell[1u];
                let _e539 = cell[2u];
                packedBits = ((vec4<f32>(_e530, _e531, _e532, _e533) * exp2((-(_e536) - (8f * _e539)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e545 = packedBits;
                bits = floor(_e545);
                let _e547 = bits;
                shifted = floor((_e547 * 0.5f));
                let _e550 = bits;
                let _e551 = shifted;
                let _e554 = shifted;
                let _e555 = shifted;
                let _e561 = w_1[1u];
                vis = mix((_e550 - (_e551 * 2f)), (_e554 - (floor((_e555 * 0.5f)) * 2f)), vec4(_e561));
                let _e564 = vis;
                let _e566 = vis;
                let _e569 = w_1[0u];
                slices = mix(_e564.xz, _e566.yw, vec2(_e569));
                let _e573 = slices[0u];
                let _e575 = slices[1u];
                let _e577 = w_1[2u];
                visibility = mix(_e573, _e575, _e577);
                let _e579 = d2_;
                let _e581 = (*lamp)[3u];
                let _e583 = (*lamp)[3u];
                radial = (1f - (_e579 / (_e581 * _e583)));
                let _e587 = direction;
                let _e588 = toLamp;
                let _e590 = d2_;
                mu = (dot(_e587, _e588) / sqrt((_e590 + 64f)));
                let _e594 = mu;
                denom = (1.2025f - (0.9f * _e594));
                let _e597 = denom;
                let _e598 = denom;
                phase = (0.7975f / (_e597 * sqrt(_e598)));
                let _e602 = transmission;
                let _e603 = nextT;
                let _e605 = visibility;
                let _e607 = radial;
                let _e609 = radial;
                let _e611 = phase;
                let _e613 = shaft;
                shaft = (_e613 + (((((_e602 - _e603) * _e605) * _e607) * _e609) * _e611));
            }
            let _e615 = nextT;
            transmission = _e615;
            continue;
        } else {
            break;
        }
        continuing {
            let _e616 = i;
            i = (_e616 + 1i);
        }
    }
    let _e618 = transmission;
    let _e619 = scatter;
    let _e620 = shaft;
    return vec3<f32>(_e618, _e619, _e620);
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_19: vec3<f32>;
    var param_20: vec3<f32>;
    var param_21: vec2<f32>;
    var param_22: f32;
    var fogAmount: f32;
    var screenUV: vec2<f32>;
    var sceneDepth: f32;
    var fragDepth: f32;
    var depthDiff: f32;
    var fadeFactor: f32;
    var phi_1239_: bool;
    var phi_1313_: bool;

    let _e193 = unnamed.fogEyeT[3u];
    if (_e193 > 0f) {
        let _e195 = fog_tex_coord_1;
        let _e197 = unnamed.fogEyeT;
        let _e201 = unnamed.fogEyeT;
        param_2 = _e201.xyz;
        param_3 = (_e195 - _e197.xyz);
        let _e204 = unnamed.fogDistanceVector;
        param_4 = _e204;
        let _e206 = unnamed.fogDepthVector;
        param_5 = _e206;
        let _e209 = unnamed.fogEyeT[3u];
        param_6 = _e209;
        let _e211 = unnamed.fogLamp;
        param_7 = _e211;
        let _e213 = unnamed.fogMaskA;
        param_8 = _e213;
        let _e215 = unnamed.fogMaskB;
        param_9 = _e215;
        let _e216 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e216;
        let _e218 = transfer[0u];
        opacity = (1f - _e218);
        let _e221 = unnamed.fogColor;
        let _e224 = transfer[1u];
        let _e227 = unnamed.fogRgb;
        let _e230 = transfer[2u];
        let _e233 = opacity;
        let _e236 = (((_e221.xyz * _e224) + (_e227.xyz * _e230)) / vec3(max(_e233, 0.000001f)));
        let _e237 = opacity;
        let _e240 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e236.x, _e236.y, _e236.z, (_e237 * _e240));
    } else {
        let _e249 = unnamed.packed_indices[0i][3u];
        let _e255 = unnamed.packed_indices[0i][3u];
        let _e260 = fog_tex_coord_1;
        let _e262 = textureSample(wired_bindless_images[(_e249 & 4095u)], wired_bindless_samplers[((_e255 >> bitcast<u32>(12i)) & 255u)], _e260.xy);
        let _e264 = unnamed.fogColor;
        fog = (_e262 * _e264);
    }
    let _e266 = frag_color0In_1;
    param_10 = _e266.xyz;
    let _e268 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e270 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e268.x, _e268.y, _e268.z, _e270);
    param_11 = 0u;
    let _e275 = frag_tex_coord0_1;
    param_12 = _e275;
    param_13 = 0i;
    let _e276 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e276;
    let _e277 = sampledColor0_;
    let _e278 = frag_color0_;
    color0_ = (_e277 * _e278);
    let _e282 = unnamed.emissionRadiance[3u];
    if (_e282 == 1f) {
        let _e286 = unnamed._pad_to_fog_light[13i];
        let _e287 = _e286.xyz;
        let _e290 = unnamed._pad_to_fog_light[14i];
        let _e291 = _e290.xyz;
        let _e294 = unnamed._pad_to_fog_light[15i];
        let _e295 = _e294.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e287.x, _e287.y, _e287.z), vec3<f32>(_e291.x, _e291.y, _e291.z), vec3<f32>(_e295.x, _e295.y, _e295.z));
        let _e309 = basis;
        let _e310 = modelPosition_1;
        position_1 = (_e309 * _e310);
        let _e312 = position_1;
        let _e313 = dpdx(_e312);
        let _e314 = position_1;
        let _e315 = dpdy(_e314);
        n = cross(_e313, _e315);
        let _e317 = n;
        let _e318 = n;
        let _e322 = n;
        n = (_e322 * inverseSqrt(max(dot(_e317, _e318), 0.00000000000000000001f)));
        let _e324 = n;
        let _e327 = unnamed._pad_to_fog_light[16i];
        let _e329 = position_1;
        if (dot(_e324, (_e327.xyz - _e329)) < 0f) {
            let _e333 = n;
            n = -(_e333);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i_1 = 1i;
        loop {
            let _e335 = i_1;
            if (_e335 < 13i) {
                let _e337 = i_1;
                let _e341 = unnamed._pad_to_fog_light[_e337][3u];
                if (_e341 <= 0f) {
                    break;
                }
                let _e343 = i_1;
                let _e344 = i_1;
                let _e346 = i_1;
                let _e350 = unnamed._pad_to_fog_light[_e343];
                param_14 = _e350;
                let _e353 = unnamed._pad_to_fog_light[(_e344 + 1i)];
                param_15 = _e353.xyz;
                let _e357 = unnamed._pad_to_fog_light[(_e346 + 2i)];
                param_16 = _e357.xyz;
                let _e359 = position_1;
                param_17 = _e359;
                let _e360 = n;
                param_18 = _e360;
                let _e361 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_14), (&param_15), (&param_16), (&param_17), (&param_18));
                let _e362 = gi;
                gi = (_e362 + _e361);
                continue;
            } else {
                break;
            }
            continuing {
                let _e364 = i_1;
                i_1 = (_e364 + 3i);
            }
        }
        let _e366 = sampledColor0_;
        let _e368 = gi;
        let _e372 = gi[3u];
        let _e376 = color0_;
        let _e378 = (_e376.xyz + ((_e366.xyz * _e368.xyz) / vec3(max(1f, _e372))));
        color0_[0u] = _e378.x;
        color0_[1u] = _e378.y;
        color0_[2u] = _e378.z;
    }
    let _e385 = color0_;
    base = _e385;
    if override_type_5_ {
        let _e387 = color0_[3u];
        if (_e387 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_1 {
            let _e390 = color0_[3u];
            if (_e390 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_2 {
                let _e393 = color0_[3u];
                if (_e393 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e395 = color0_;
    base = _e395;
    phi_1239_ = override_type_5_3;
    if override_type_5_3 {
        let _e397 = unnamed.worldLightParams;
        phi_1239_ = any((_e397.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e402 = phi_1239_;
    if _e402 {
        let _e405 = unnamed.worldLightParams[1u];
        wetness = clamp(_e405, 0f, 1f);
        let _e409 = unnamed.worldLightParams[2u];
        frost = clamp(_e409, 0f, 1f);
        let _e411 = base;
        luminance = dot(_e411.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e414 = wetness;
        let _e416 = base;
        let _e418 = (_e416.xyz * mix(1f, 0.82f, _e414));
        base[0u] = _e418.x;
        base[1u] = _e418.y;
        base[2u] = _e418.z;
        let _e425 = base;
        let _e427 = luminance;
        let _e429 = luminance;
        let _e431 = luminance;
        let _e433 = frost;
        let _e436 = mix(_e425.xyz, vec3<f32>((_e427 * 0.88f), (_e429 * 0.94f), _e431), vec3((_e433 * 0.55f)));
        base[0u] = _e436.x;
        base[1u] = _e436.y;
        base[2u] = _e436.z;
    }
    let _e445 = unnamed.materialFactors[0u];
    if (_e445 >= 0f) {
        let _e448 = unnamed.materialBaseColor;
        let _e449 = base;
        base = (_e449 * _e448);
    }
    let _e454 = unnamed.packed_indices[2i][3u];
    let _e456 = ((_e454 != 0u) && override_type_5_4);
    phi_1313_ = _e456;
    if _e456 {
        let _e457 = textureDimensions(gtaoMap, 0i);
        phi_1313_ = (vec2<i32>(_e457).x > 8i);
    }
    let _e462 = phi_1313_;
    if _e462 {
        let _e463 = sampledColor0_;
        tint_1 = _e463.xyz;
        let _e465 = sampledColor0_;
        baked_1 = _e465.xyz;
        let _e467 = gl_FragCoord_1;
        let _e470 = textureLoad(gtaoMap, vec2<i32>(_e467.xy), 0i);
        let _e471 = tint_1;
        param_19 = _e471;
        let _e472 = baked_1;
        param_20 = _e472;
        param_21 = _e470.xy;
        let _e475 = gl_FragCoord_1[3u];
        param_22 = _e475;
        let _e476 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_19), (&param_20), (&param_21), (&param_22));
        let _e477 = base;
        let _e479 = (_e477.xyz * _e476);
        base[0u] = _e479.x;
        base[1u] = _e479.y;
        base[2u] = _e479.z;
    }
    let _e486 = color0_;
    let _e489 = unnamed.emissionRadiance;
    let _e492 = base;
    let _e494 = (_e492.xyz + (_e486.xyz * _e489.xyz));
    base[0u] = _e494.x;
    base[1u] = _e494.y;
    base[2u] = _e494.z;
    let _e501 = wired_advanced_fog_enabled_u0028_();
    if _e501 {
        let _e502 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e502;
        if override_type_5_5 {
            let _e503 = fogAmount;
            let _e505 = base;
            let _e507 = (_e505.xyz * (1f - _e503));
            base[0u] = _e507.x;
            base[1u] = _e507.y;
            base[2u] = _e507.z;
        } else {
            if override_type_5_6 {
                let _e514 = fogAmount;
                let _e516 = base;
                base = (_e516 * (1f - _e514));
            } else {
                if override_type_5_7 {
                    let _e518 = fogAmount;
                    let _e521 = base[3u];
                    base[3u] = (_e521 * (1f - _e518));
                } else {
                    let _e524 = base;
                    let _e527 = unnamed.advancedFogColorDensity;
                    let _e529 = fogAmount;
                    let _e531 = mix(_e524.xyz, _e527.xyz, vec3(_e529));
                    base[0u] = _e531.x;
                    base[1u] = _e531.y;
                    base[2u] = _e531.z;
                }
            }
        }
    } else {
        if override_type_5_8 {
            let _e538 = base;
            let _e541 = fog[3u];
            let _e543 = (_e538.xyz * (1f - _e541));
            base[0u] = _e543.x;
            base[1u] = _e543.y;
            base[2u] = _e543.z;
        } else {
            if override_type_5_9 {
                let _e550 = base;
                let _e552 = fog[3u];
                base = (_e550 * (1f - _e552));
            } else {
                if override_type_5_10 {
                    let _e556 = base[3u];
                    let _e558 = fog[3u];
                    base[3u] = (_e556 * (1f - _e558));
                } else {
                    let _e562 = base;
                    let _e563 = fog;
                    let _e565 = fog[3u];
                    base = mix(_e562, _e563, vec4(_e565));
                }
            }
        }
    }
    if override_type_5_11 {
        let _e569 = base[3u];
        if (_e569 == 0f) {
            discard;
        }
    } else {
        if override_type_5_12 {
            let _e571 = base;
            let _e573 = base;
            if (dot(_e571.xyz, _e573.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e577 = gl_FragCoord_1;
    let _e582 = unnamed.packed_indices[1i][0u];
    let _e588 = unnamed.packed_indices[1i][0u];
    let _e593 = textureDimensions(wired_bindless_images[(_e582 & 4095u)], 0i);
    screenUV = (_e577.xy / vec2<f32>(vec2<i32>(_e593)));
    let _e600 = unnamed.packed_indices[1i][0u];
    let _e606 = unnamed.packed_indices[1i][0u];
    let _e611 = screenUV;
    let _e612 = textureSample(wired_bindless_images[(_e600 & 4095u)], wired_bindless_samplers[((_e606 >> bitcast<u32>(12i)) & 255u)], _e611);
    sceneDepth = _e612.x;
    let _e615 = gl_FragCoord_1[2u];
    fragDepth = _e615;
    let _e616 = fragDepth;
    let _e617 = sceneDepth;
    depthDiff = (_e616 - _e617);
    let _e620 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e620);
    let _e622 = fadeFactor;
    let _e624 = base[3u];
    base[3u] = (_e624 * _e622);
    let _e627 = fadeFactor;
    let _e628 = base;
    let _e630 = (_e628.xyz * _e627);
    base[0u] = _e630.x;
    base[1u] = _e630.y;
    base[2u] = _e630.z;
    let _e637 = base;
    out_color = _e637;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    main_1();
    let _e11 = out_color;
    return _e11;
}
