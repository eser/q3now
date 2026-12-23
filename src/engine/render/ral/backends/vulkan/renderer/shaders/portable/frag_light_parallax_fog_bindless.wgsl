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

@id(15) override normal_format: i32 = 0i;
override override_type_8_: bool = (normal_format == 0i);
override override_type_8_1: bool = (normal_format == 1i);
@id(4) override tex_domain: i32 = 0i;
@id(13) override parallax_steps: i32 = 8i;
@id(12) override parallax_scale: f32 = 0.03f;
@id(3) override alpha_to_coverage: i32 = 0i;
override override_type_8_2: bool = (alpha_to_coverage != 0i);
@id(0) override alpha_test_func: i32 = 0i;
override override_type_8_3: bool = (alpha_test_func == 1i);
override override_type_8_4: bool = (alpha_test_func == 2i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_8_5: bool = (alpha_test_func == 3i);
override override_type_8_6: bool = (alpha_test_func == 1i);
override override_type_8_7: bool = (alpha_test_func == 2i);
override override_type_8_8: bool = (alpha_test_func == 3i);
@id(5) override abs_light: i32 = 0i;
override override_type_8_9: bool = (abs_light != 0i);

@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> gl_FragCoord_1: vec4<f32>;
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_position_1: vec3<f32>;
var<private> frag_tex_coord_1: vec2<f32>;
var<private> N_1: vec3<f32>;
var<private> V_1: vec4<f32>;
var<private> L_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e116 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e116 + 0.5f));
    let _e121 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e123 = fogType;
    let _e126 = fogType;
    return (((_e121 > 0.5f) && (_e123 >= 1i)) && (_e126 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e116 = wired_advanced_fog_enabled_u0028_();
    if !(_e116) {
        return 0f;
    }
    let _e119 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e119, 0.000001f));
    let _e124 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e124 + 0.5f));
    let _e127 = fogType_1;
    if (_e127 == 1i) {
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e131 <= 0f) {
            return 0f;
        }
        let _e133 = viewDepth;
        let _e136 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e133 / _e136), 0f, 1f);
    }
    let _e141 = unnamed.advancedFogColorDensity[3u];
    let _e143 = viewDepth;
    opticalDepth = (max(_e141, 0f) * _e143);
    let _e145 = fogType_1;
    if (_e145 == 2i) {
        let _e147 = opticalDepth;
        return clamp((1f - exp(-(_e147))), 0f, 1f);
    }
    let _e152 = opticalDepth;
    let _e153 = opticalDepth;
    return clamp((1f - exp(-((_e152 * _e153)))), 0f, 1f);
}

fn CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b(threshold: ptr<function, f32>, alpha: ptr<function, f32>, tc: ptr<function, vec2<f32>>) -> f32 {
    var ts: vec2<i32>;
    var dx: f32;
    var dy: f32;
    var dxy: f32;
    var scale: f32;
    var ac: f32;

    let _e125 = unnamed.packed_indices[0i][0u];
    let _e131 = unnamed.packed_indices[0i][0u];
    let _e136 = textureDimensions(wired_bindless_images[(_e125 & 4095u)], 0i);
    ts = vec2<i32>(_e136);
    let _e139 = (*tc)[0u];
    let _e141 = ts[0u];
    let _e144 = dpdx((_e139 * f32(_e141)));
    dx = max(abs(_e144), 0.001f);
    let _e148 = (*tc)[1u];
    let _e150 = ts[1u];
    let _e153 = dpdy((_e148 * f32(_e150)));
    dy = max(abs(_e153), 0.001f);
    let _e156 = dx;
    let _e157 = dy;
    dxy = max(_e156, _e157);
    let _e159 = dxy;
    scale = max((1f / _e159), 1f);
    let _e162 = (*threshold);
    let _e163 = (*alpha);
    let _e164 = (*threshold);
    let _e166 = scale;
    ac = (_e162 + ((_e163 - _e164) * _e166));
    let _e169 = ac;
    return _e169;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e117 = (*c);
    (*c) = max(_e117, vec3<f32>(0f, 0f, 0f));
    let _e119 = (*c);
    cutoff = (_e119 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e121 = (*c);
    lo = (_e121 / vec3(12.92f));
    let _e124 = (*c);
    hi = pow(((_e124 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e129 = hi;
    let _e130 = lo;
    let _e131 = cutoff;
    return mix(_e129, _e130, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e131));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;

    let _e118 = (*role);
    let _e120 = (*role);
    let _e125 = unnamed.packed_indices[(_e118 / 4u)][(_e120 % 4u)];
    let _e128 = (*role);
    let _e130 = (*role);
    let _e135 = unnamed.packed_indices[(_e128 / 4u)][(_e130 % 4u)];
    let _e140 = (*uv);
    let _e141 = textureSample(wired_bindless_images[(_e125 & 4095u)], wired_bindless_samplers[((_e135 >> bitcast<u32>(12i)) & 255u)], _e140);
    c_1 = _e141;
    let _e142 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e142))) != 0i) {
        let _e147 = c_1;
        return _e147;
    }
    let _e148 = c_1;
    param = _e148.xyz;
    let _e150 = sRGBToLinear_u0028_vf3_u003b((&param));
    c_1[0u] = _e150.x;
    c_1[1u] = _e150.y;
    c_1[2u] = _e150.z;
    let _e157 = c_1;
    return _e157;
}

fn wired_bl_sample_normal_u0028_u1_u003b_vf2_u003b(role_1: ptr<function, u32>, uv_1: ptr<function, vec2<f32>>) -> vec3<f32> {
    var xy: vec2<f32>;
    var local: vec2<f32>;

    if override_type_8_ {
        let _e117 = (*role_1);
        let _e119 = (*role_1);
        let _e124 = unnamed.packed_indices[(_e117 / 4u)][(_e119 % 4u)];
        let _e127 = (*role_1);
        let _e129 = (*role_1);
        let _e134 = unnamed.packed_indices[(_e127 / 4u)][(_e129 % 4u)];
        let _e139 = (*uv_1);
        let _e140 = textureSample(wired_bindless_images[(_e124 & 4095u)], wired_bindless_samplers[((_e134 >> bitcast<u32>(12i)) & 255u)], _e139);
        return ((_e140.xyz * 2f) - vec3(1f));
    }
    if override_type_8_1 {
        let _e145 = (*role_1);
        let _e147 = (*role_1);
        let _e152 = unnamed.packed_indices[(_e145 / 4u)][(_e147 % 4u)];
        let _e155 = (*role_1);
        let _e157 = (*role_1);
        let _e162 = unnamed.packed_indices[(_e155 / 4u)][(_e157 % 4u)];
        let _e167 = (*uv_1);
        let _e168 = textureSample(wired_bindless_images[(_e152 & 4095u)], wired_bindless_samplers[((_e162 >> bitcast<u32>(12i)) & 255u)], _e167);
        local = ((_e168.xy * 2f) - vec2(1f));
    } else {
        let _e173 = (*role_1);
        let _e175 = (*role_1);
        let _e180 = unnamed.packed_indices[(_e173 / 4u)][(_e175 % 4u)];
        let _e183 = (*role_1);
        let _e185 = (*role_1);
        let _e190 = unnamed.packed_indices[(_e183 / 4u)][(_e185 % 4u)];
        let _e195 = (*uv_1);
        let _e196 = textureSample(wired_bindless_images[(_e180 & 4095u)], wired_bindless_samplers[((_e190 >> bitcast<u32>(12i)) & 255u)], _e195);
        local = _e196.xy;
    }
    let _e198 = local;
    xy = _e198;
    let _e199 = xy;
    let _e200 = xy;
    let _e201 = xy;
    return vec3<f32>(_e199.x, _e199.y, sqrt(max(0f, (1f - dot(_e200, _e201)))));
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
    var uv_2: vec3<f32>;
    var cell: vec3<f32>;
    var w: vec3<f32>;
    var x: i32;
    var a0_: f32;
    var local_1: f32;
    var a1_: f32;
    var local_2: f32;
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
    var phi_778_: bool;

    let _e181 = (*lower);
    lo_1 = _e181.xyz;
    let _e183 = (*upper);
    hi_1 = _e183.xyz;
    let _e185 = (*ray);
    let _e188 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e185)) / max(abs(_e188), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e192 = lo_1;
    let _e193 = (*eye);
    let _e195 = inv;
    a = ((_e192 - _e193) * _e195);
    let _e197 = hi_1;
    let _e198 = (*eye);
    let _e200 = inv;
    b = ((_e197 - _e198) * _e200);
    let _e202 = a;
    let _e203 = b;
    nearT = min(_e202, _e203);
    let _e205 = a;
    let _e206 = b;
    farT = max(_e205, _e206);
    let _e209 = nearT[0u];
    let _e211 = nearT[1u];
    let _e213 = nearT[2u];
    enter = max(0f, max(_e209, max(_e211, _e213)));
    let _e218 = farT[0u];
    let _e220 = farT[1u];
    let _e222 = farT[2u];
    leave = min(1f, min(_e218, min(_e220, _e222)));
    let _e226 = leave;
    let _e227 = enter;
    if (_e226 <= _e227) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale_1 = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e230 = (*lower)[3u];
    let _e232 = scale_1;
    p = floor((vec4(_e230) / _e232));
    let _e236 = (*upper)[3u];
    let _e238 = scale_1;
    q = floor((vec4(_e236) / _e238));
    let _e241 = p;
    let _e242 = p;
    p = ((_e241 - (floor((_e242 / vec4(64f))) * 64f)) / vec4(63f));
    let _e250 = q;
    let _e251 = q;
    q = ((_e250 - (floor((_e251 / vec4(64f))) * 64f)) / vec4(63f));
    let _e259 = hi_1;
    let _e260 = lo_1;
    extent = ((_e259 - _e260) + vec3<f32>(0f, 0f, 128f));
    let _e263 = lo_1;
    let _e264 = p;
    let _e266 = extent;
    lightA = (_e263 + (_e264.xyz * _e266));
    let _e269 = lo_1;
    let _e270 = q;
    let _e272 = extent;
    lightB = (_e269 + (_e270.xyz * _e272));
    let _e276 = hi_1[2u];
    let _e278 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e276 - _e278) * 0.4f)));
    let _e283 = (*ray);
    distanceToSurface = max(length(_e283), 0.0001f);
    let _e286 = (*ray);
    let _e287 = distanceToSurface;
    direction = (_e286 / vec3(_e287));
    let _e290 = leave;
    let _e291 = enter;
    strideT = ((_e290 - _e291) * 0.25f);
    let _e294 = distanceToSurface;
    let _e295 = strideT;
    let _e297 = (*extinction);
    stepStops = ((_e294 * _e295) * _e297);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e299 = lo_1;
    let _e300 = (*lamp);
    let _e303 = (*lamp)[3u];
    gridLo = max(_e299, (_e300.xyz - vec3(_e303)));
    let _e307 = hi_1;
    let _e308 = (*lamp);
    let _e311 = (*lamp)[3u];
    gridHi = min(_e307, (_e308.xyz + vec3(_e311)));
    let _e315 = gridHi;
    let _e316 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e315 - _e316), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e320 = i;
        if (_e320 < 4i) {
            let _e322 = (*eye);
            let _e323 = (*ray);
            let _e324 = enter;
            let _e325 = i;
            let _e328 = strideT;
            pos = (_e322 + (_e323 * (_e324 + ((f32(_e325) + 0.5f) * _e328))));
            let _e334 = hi_1[2u];
            let _e336 = pos[2u];
            height = max((_e334 - _e336), 0f);
            let _e339 = pos;
            fold = sin(dot(_e339, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e342 = fold;
            let _e343 = pos;
            let _e345 = fold;
            strata = (_e342 * sin((dot(_e343, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e345)));
            let _e349 = height;
            let _e350 = strata;
            layer = max(0f, (_e349 * (1f + (0.32f * _e350))));
            let _e355 = edge;
            let _e356 = layer;
            let _e358 = height;
            let _e364 = strata;
            density = ((smoothstep(0f, _e355, _e356) * (0.78f + (0.42f * min((_e358 / 64f), 1f)))) * (1f + (0.22f * _e364)));
            let _e368 = transmission;
            let _e369 = stepStops;
            let _e371 = density;
            nextT = (_e368 * exp2((-(_e369) * _e371)));
            let _e375 = lightA;
            let _e376 = pos;
            da = (_e375 - _e376);
            let _e378 = lightB;
            let _e379 = pos;
            db = (_e378 - _e379);
            let _e381 = da;
            let _e382 = da;
            fallA = (16384f / (16384f + dot(_e381, _e382)));
            let _e386 = db;
            let _e387 = db;
            fallB = (16384f / (16384f + dot(_e386, _e387)));
            let _e392 = p[3u];
            let _e393 = fallA;
            let _e395 = direction;
            let _e396 = da;
            let _e399 = fallA;
            let _e406 = q[3u];
            let _e407 = fallB;
            let _e409 = direction;
            let _e410 = db;
            let _e413 = fallB;
            direct = (((_e392 * _e393) * (1f + (((0.65f * dot(_e395, _e396)) * sqrt(_e399)) / 128f))) + ((_e406 * _e407) * (1f + (((0.65f * dot(_e409, _e410)) * sqrt(_e413)) / 128f))));
            let _e421 = p[3u];
            let _e423 = q[3u];
            let _e427 = direct;
            source = ((1f - (0.12f * max(_e421, _e423))) + (1.1f * _e427));
            let _e430 = transmission;
            let _e431 = nextT;
            let _e433 = source;
            let _e435 = scatter;
            scatter = (_e435 + ((_e430 - _e431) * _e433));
            let _e437 = (*lamp);
            let _e439 = pos;
            toLamp = (_e437.xyz - _e439);
            let _e441 = toLamp;
            let _e442 = toLamp;
            d2_ = dot(_e441, _e442);
            let _e445 = (*lamp)[3u];
            let _e446 = (_e445 > 0f);
            phi_778_ = _e446;
            if _e446 {
                let _e447 = d2_;
                let _e449 = (*lamp)[3u];
                let _e451 = (*lamp)[3u];
                phi_778_ = (_e447 < (_e449 * _e451));
            }
            let _e455 = phi_778_;
            if _e455 {
                let _e456 = pos;
                let _e457 = gridLo;
                let _e459 = gridScale;
                uv_2 = clamp((((_e456 - _e457) * _e459) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e463 = uv_2;
                cell = min(floor(_e463), vec3<f32>(6f, 6f, 1f));
                let _e466 = uv_2;
                let _e467 = cell;
                w = (_e466 - _e467);
                let _e470 = cell[0u];
                x = i32(_e470);
                let _e472 = x;
                if (_e472 < 4i) {
                    let _e474 = x;
                    let _e477 = (*maskA)[(_e474 & 3i)];
                    local_1 = _e477;
                } else {
                    let _e478 = x;
                    let _e481 = (*maskB)[(_e478 & 3i)];
                    local_1 = _e481;
                }
                let _e482 = local_1;
                a0_ = _e482;
                let _e483 = x;
                if (_e483 < 3i) {
                    let _e485 = x;
                    let _e489 = (*maskA)[((_e485 + 1i) & 3i)];
                    local_2 = _e489;
                } else {
                    let _e490 = x;
                    let _e494 = (*maskB)[((_e490 + 1i) & 3i)];
                    local_2 = _e494;
                }
                let _e495 = local_2;
                a1_ = _e495;
                let _e496 = a0_;
                let _e497 = a1_;
                let _e498 = a0_;
                let _e499 = a1_;
                let _e502 = cell[1u];
                let _e505 = cell[2u];
                packedBits = ((vec4<f32>(_e496, _e497, _e498, _e499) * exp2((-(_e502) - (8f * _e505)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e511 = packedBits;
                bits = floor(_e511);
                let _e513 = bits;
                shifted = floor((_e513 * 0.5f));
                let _e516 = bits;
                let _e517 = shifted;
                let _e520 = shifted;
                let _e521 = shifted;
                let _e527 = w[1u];
                vis = mix((_e516 - (_e517 * 2f)), (_e520 - (floor((_e521 * 0.5f)) * 2f)), vec4(_e527));
                let _e530 = vis;
                let _e532 = vis;
                let _e535 = w[0u];
                slices = mix(_e530.xz, _e532.yw, vec2(_e535));
                let _e539 = slices[0u];
                let _e541 = slices[1u];
                let _e543 = w[2u];
                visibility = mix(_e539, _e541, _e543);
                let _e545 = d2_;
                let _e547 = (*lamp)[3u];
                let _e549 = (*lamp)[3u];
                radial = (1f - (_e545 / (_e547 * _e549)));
                let _e553 = direction;
                let _e554 = toLamp;
                let _e556 = d2_;
                mu = (dot(_e553, _e554) / sqrt((_e556 + 64f)));
                let _e560 = mu;
                denom = (1.2025f - (0.9f * _e560));
                let _e563 = denom;
                let _e564 = denom;
                phase = (0.7975f / (_e563 * sqrt(_e564)));
                let _e568 = transmission;
                let _e569 = nextT;
                let _e571 = visibility;
                let _e573 = radial;
                let _e575 = radial;
                let _e577 = phase;
                let _e579 = shaft;
                shaft = (_e579 + (((((_e568 - _e569) * _e571) * _e573) * _e575) * _e577));
            }
            let _e581 = nextT;
            transmission = _e581;
            continue;
        } else {
            break;
        }
        continuing {
            let _e582 = i;
            i = (_e582 + 1i);
        }
    }
    let _e584 = transmission;
    let _e585 = scatter;
    let _e586 = shaft;
    return vec3<f32>(_e584, _e585, _e586);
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
    var dp1_: vec3<f32>;
    var dp2_: vec3<f32>;
    var duv1_: vec2<f32>;
    var duv2_: vec2<f32>;
    var dp2perp: vec3<f32>;
    var dp1perp: vec3<f32>;
    var T: vec3<f32>;
    var B: vec3<f32>;
    var invmax: f32;
    var TBN: mat3x3<f32>;
    var viewTS: vec3<f32>;
    var layerDepth: f32;
    var currentDepth: f32;
    var deltaUV: vec2<f32>;
    var currentUV: vec2<f32>;
    var currentMapDepth: f32;
    var i_1: i32;
    var i_2: i32;
    var parallax_tc: vec2<f32>;
    var mapNormal: vec3<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var Np: vec3<f32>;
    var base: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var param_14: f32;
    var param_15: f32;
    var param_16: vec2<f32>;
    var param_17: f32;
    var param_18: f32;
    var param_19: vec2<f32>;
    var lightColorRadius: vec4<f32>;
    var nL: vec3<f32>;
    var nV: vec3<f32>;
    var intensFactor: f32;
    var intens: vec3<f32>;
    var fogAmount: f32;
    var diffuse: f32;
    var specFactor: f32;
    var spec: vec4<f32>;

    let _e168 = unnamed.fogEyeT[3u];
    if (_e168 > 0f) {
        let _e170 = fog_tex_coord_1;
        let _e172 = unnamed.fogEyeT;
        let _e176 = unnamed.fogEyeT;
        param_1 = _e176.xyz;
        param_2 = (_e170 - _e172.xyz);
        let _e179 = unnamed.fogDistanceVector;
        param_3 = _e179;
        let _e181 = unnamed.fogDepthVector;
        param_4 = _e181;
        let _e184 = unnamed.fogEyeT[3u];
        param_5 = _e184;
        param_6 = vec4<f32>(0f, 0f, 0f, 0f);
        param_7 = vec4<f32>(0f, 0f, 0f, 0f);
        param_8 = vec4<f32>(0f, 0f, 0f, 0f);
        let _e185 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_1), (&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8));
        transfer = _e185;
        let _e187 = transfer[0u];
        opacity = (1f - _e187);
        let _e190 = transfer[1u];
        let _e191 = opacity;
        let _e194 = vec3((_e190 / max(_e191, 0.000001f)));
        let _e195 = opacity;
        fog = vec4<f32>(_e194.x, _e194.y, _e194.z, _e195);
    } else {
        let _e203 = unnamed.packed_indices[0i][1u];
        let _e209 = unnamed.packed_indices[0i][1u];
        let _e214 = fog_tex_coord_1;
        let _e216 = textureSample(wired_bindless_images[(_e203 & 4095u)], wired_bindless_samplers[((_e209 >> bitcast<u32>(12i)) & 255u)], _e214.xy);
        fog = _e216;
    }
    let _e217 = frag_position_1;
    let _e218 = dpdx(_e217);
    dp1_ = _e218;
    let _e219 = frag_position_1;
    let _e220 = dpdy(_e219);
    dp2_ = _e220;
    let _e221 = frag_tex_coord_1;
    let _e222 = dpdx(_e221);
    duv1_ = _e222;
    let _e223 = frag_tex_coord_1;
    let _e224 = dpdy(_e223);
    duv2_ = _e224;
    let _e225 = dp2_;
    let _e226 = N_1;
    dp2perp = cross(_e225, _e226);
    let _e228 = N_1;
    let _e229 = dp1_;
    dp1perp = cross(_e228, _e229);
    let _e231 = dp2perp;
    let _e233 = duv1_[0u];
    let _e235 = dp1perp;
    let _e237 = duv2_[0u];
    T = ((_e231 * _e233) + (_e235 * _e237));
    let _e240 = dp2perp;
    let _e242 = duv1_[1u];
    let _e244 = dp1perp;
    let _e246 = duv2_[1u];
    B = ((_e240 * _e242) + (_e244 * _e246));
    let _e249 = T;
    let _e250 = T;
    let _e252 = B;
    let _e253 = B;
    invmax = inverseSqrt(max(dot(_e249, _e250), dot(_e252, _e253)));
    let _e257 = T;
    let _e258 = invmax;
    let _e259 = (_e257 * _e258);
    let _e260 = B;
    let _e261 = invmax;
    let _e262 = (_e260 * _e261);
    let _e263 = N_1;
    TBN = mat3x3<f32>(vec3<f32>(_e259.x, _e259.y, _e259.z), vec3<f32>(_e262.x, _e262.y, _e262.z), vec3<f32>(_e263.x, _e263.y, _e263.z));
    let _e277 = TBN;
    let _e279 = V_1;
    viewTS = normalize((transpose(_e277) * normalize(_e279.xyz)));
    layerDepth = (1f / f32(parallax_steps));
    currentDepth = 0f;
    let _e286 = viewTS;
    let _e290 = viewTS[2u];
    deltaUV = ((_e286.xy * parallax_scale) / vec2((_e290 + 0.42f)));
    let _e295 = deltaUV;
    deltaUV = (_e295 / vec2(f32(parallax_steps)));
    let _e298 = frag_tex_coord_1;
    currentUV = _e298;
    let _e302 = unnamed.packed_indices[1i][1u];
    let _e308 = unnamed.packed_indices[1i][1u];
    let _e313 = currentUV;
    let _e314 = textureSample(wired_bindless_images[(_e302 & 4095u)], wired_bindless_samplers[((_e308 >> bitcast<u32>(12i)) & 255u)], _e313);
    currentMapDepth = (1f - _e314.w);
    i_1 = 0i;
    loop {
        let _e317 = i_1;
        let _e319 = currentDepth;
        let _e320 = currentMapDepth;
        if ((_e317 < parallax_steps) && (_e319 < _e320)) {
            let _e323 = deltaUV;
            let _e324 = currentUV;
            currentUV = (_e324 - _e323);
            let _e329 = unnamed.packed_indices[1i][1u];
            let _e335 = unnamed.packed_indices[1i][1u];
            let _e340 = currentUV;
            let _e341 = textureSample(wired_bindless_images[(_e329 & 4095u)], wired_bindless_samplers[((_e335 >> bitcast<u32>(12i)) & 255u)], _e340);
            currentMapDepth = (1f - _e341.w);
            let _e344 = layerDepth;
            let _e345 = currentDepth;
            currentDepth = (_e345 + _e344);
            continue;
        } else {
            break;
        }
        continuing {
            let _e347 = i_1;
            i_1 = (_e347 + 1i);
        }
    }
    i_2 = 0i;
    loop {
        let _e349 = i_2;
        if (_e349 < 2i) {
            let _e351 = deltaUV;
            deltaUV = (_e351 * 0.5f);
            let _e353 = layerDepth;
            layerDepth = (_e353 * 0.5f);
            let _e355 = currentDepth;
            let _e356 = currentMapDepth;
            if (_e355 > _e356) {
                let _e358 = deltaUV;
                let _e359 = currentUV;
                currentUV = (_e359 + _e358);
                let _e361 = layerDepth;
                let _e362 = currentDepth;
                currentDepth = (_e362 - _e361);
            } else {
                let _e364 = deltaUV;
                let _e365 = currentUV;
                currentUV = (_e365 - _e364);
                let _e367 = layerDepth;
                let _e368 = currentDepth;
                currentDepth = (_e368 + _e367);
            }
            let _e373 = unnamed.packed_indices[1i][1u];
            let _e379 = unnamed.packed_indices[1i][1u];
            let _e384 = currentUV;
            let _e385 = textureSample(wired_bindless_images[(_e373 & 4095u)], wired_bindless_samplers[((_e379 >> bitcast<u32>(12i)) & 255u)], _e384);
            currentMapDepth = (1f - _e385.w);
            continue;
        } else {
            break;
        }
        continuing {
            let _e388 = i_2;
            i_2 = (_e388 + 1i);
        }
    }
    let _e390 = currentUV;
    parallax_tc = _e390;
    param_9 = 5u;
    let _e391 = parallax_tc;
    param_10 = _e391;
    let _e392 = wired_bl_sample_normal_u0028_u1_u003b_vf2_u003b((&param_9), (&param_10));
    mapNormal = _e392;
    let _e393 = TBN;
    let _e394 = mapNormal;
    Np = normalize((_e393 * _e394));
    param_11 = 0u;
    let _e397 = parallax_tc;
    param_12 = _e397;
    param_13 = 0i;
    let _e398 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    base = _e398;
    if override_type_8_2 {
        if override_type_8_3 {
            let _e400 = base[3u];
            base[3u] = select(0f, 1f, (_e400 > 0f));
        } else {
            if override_type_8_4 {
                let _e405 = base[3u];
                param_14 = alpha_test_value;
                param_15 = (1f - _e405);
                let _e407 = frag_tex_coord_1;
                param_16 = _e407;
                let _e408 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_14), (&param_15), (&param_16));
                base[3u] = _e408;
            } else {
                if override_type_8_5 {
                    param_17 = alpha_test_value;
                    let _e411 = base[3u];
                    param_18 = _e411;
                    let _e412 = frag_tex_coord_1;
                    param_19 = _e412;
                    let _e413 = CorrectAlpha_u0028_f1_u003b_f1_u003b_vf2_u003b((&param_17), (&param_18), (&param_19));
                    base[3u] = _e413;
                }
            }
        }
    } else {
        if override_type_8_6 {
            let _e416 = base[3u];
            if (_e416 == alpha_test_value) {
                discard;
            }
        } else {
            if override_type_8_7 {
                let _e419 = base[3u];
                if (_e419 >= alpha_test_value) {
                    discard;
                }
            } else {
                if override_type_8_8 {
                    let _e422 = base[3u];
                    if (_e422 < alpha_test_value) {
                        discard;
                    }
                }
            }
        }
    }
    let _e425 = unnamed.lightColor;
    lightColorRadius = _e425;
    let _e426 = L_1;
    nL = normalize(_e426.xyz);
    let _e429 = V_1;
    nV = normalize(_e429.xyz);
    let _e432 = L_1;
    let _e434 = L_1;
    let _e438 = lightColorRadius[3u];
    intensFactor = (1f - (dot(_e432.xyz, _e434.xyz) * _e438));
    let _e441 = intensFactor;
    if (_e441 <= 0f) {
        discard;
    }
    let _e443 = lightColorRadius;
    let _e445 = intensFactor;
    intens = (_e443.xyz * _e445);
    let _e447 = wired_advanced_fog_amount_u0028_();
    fogAmount = _e447;
    let _e448 = wired_advanced_fog_enabled_u0028_();
    if !(_e448) {
        let _e451 = fog[3u];
        fogAmount = _e451;
    }
    let _e452 = fogAmount;
    let _e454 = base;
    let _e456 = (_e454.xyz * (1f - _e452));
    base[0u] = _e456.x;
    base[1u] = _e456.y;
    base[2u] = _e456.z;
    let _e463 = Np;
    let _e464 = nL;
    diffuse = dot(_e463, _e464);
    let _e466 = Np;
    let _e467 = nL;
    let _e468 = nV;
    specFactor = dot(_e466, normalize((_e467 + _e468)));
    if override_type_8_9 {
        let _e472 = diffuse;
        let _e473 = Np;
        let _e474 = nV;
        if ((_e472 * dot(_e473, _e474)) <= 0f) {
            discard;
        }
        let _e478 = diffuse;
        diffuse = abs(_e478);
        let _e480 = specFactor;
        specFactor = abs(_e480);
    } else {
        let _e482 = diffuse;
        diffuse = max(_e482, 0f);
        let _e484 = specFactor;
        specFactor = max(_e484, 0f);
    }
    let _e486 = specFactor;
    let _e490 = base;
    spec = ((vec4((pow(_e486, 10f) * 0.25f)) * _e490) * 0.8f);
    let _e493 = base;
    let _e494 = diffuse;
    let _e497 = spec;
    let _e499 = intens;
    out_color = (((_e493 * vec4(_e494)) + _e497) * vec4<f32>(_e499.x, _e499.y, _e499.z, 1f));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(5) frag_position: vec3<f32>, @location(0) frag_tex_coord: vec2<f32>, @location(1) N: vec3<f32>, @location(3) V: vec4<f32>, @location(2) L: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_position_1 = frag_position;
    frag_tex_coord_1 = frag_tex_coord;
    N_1 = N;
    V_1 = V;
    L_1 = L;
    main_1();
    let _e15 = out_color;
    return _e15;
}
