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
@id(10) override acff: i32 = 0i;
override override_type_5_4: bool = (acff == 1i);
override override_type_5_5: bool = (acff == 2i);
override override_type_5_6: bool = (acff == 3i);
override override_type_5_7: bool = (acff == 1i);
override override_type_5_8: bool = (acff == 2i);
override override_type_5_9: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_10: bool = (discard_mode == 1i);
override override_type_5_11: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e134 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e134 + 0.5f));
    let _e139 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e141 = fogType;
    let _e144 = fogType;
    return (((_e139 > 0.5f) && (_e141 >= 1i)) && (_e144 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e134 = wired_advanced_fog_enabled_u0028_();
    if !(_e134) {
        return 0f;
    }
    let _e137 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e137, 0.000001f));
    let _e142 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e142 + 0.5f));
    let _e145 = fogType_1;
    if (_e145 == 1i) {
        let _e149 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e149 <= 0f) {
            return 0f;
        }
        let _e151 = viewDepth;
        let _e154 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e151 / _e154), 0f, 1f);
    }
    let _e159 = unnamed.advancedFogColorDensity[3u];
    let _e161 = viewDepth;
    opticalDepth = (max(_e159, 0f) * _e161);
    let _e163 = fogType_1;
    if (_e163 == 2i) {
        let _e165 = opticalDepth;
        return clamp((1f - exp(-(_e165))), 0f, 1f);
    }
    let _e170 = opticalDepth;
    let _e171 = opticalDepth;
    return clamp((1f - exp(-((_e170 * _e171)))), 0f, 1f);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e139 = (*position);
    let _e140 = (*anchor);
    delta = (_e139 - _e140.xyz);
    let _e143 = (*axis);
    let _e144 = (*normal);
    facing = max(dot(_e143, _e144), 0f);
    let _e147 = facing;
    let _e148 = delta;
    let _e149 = delta;
    let _e152 = (*anchor)[3u];
    w = (_e147 / (1f + (dot(_e148, _e149) * _e152)));
    let _e156 = (*irradiance);
    let _e161 = w;
    let _e162 = w;
    return (vec4<f32>(_e156.x, _e156.y, _e156.z, 1f) * (_e161 * _e162));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e134 = (*rgb);
    let _e137 = unnamed.worldLightParams[0u];
    boosted = (_e134 * _e137);
    let _e140 = boosted[0u];
    let _e142 = boosted[1u];
    let _e144 = boosted[2u];
    peak = max(_e140, max(_e142, _e144));
    let _e147 = peak;
    if (_e147 > 1f) {
        let _e149 = peak;
        let _e150 = boosted;
        boosted = (_e150 / vec3(_e149));
    }
    let _e153 = boosted;
    return _e153;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e135 = (*c);
    (*c) = max(_e135, vec3<f32>(0f, 0f, 0f));
    let _e137 = (*c);
    cutoff = (_e137 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e139 = (*c);
    lo = (_e139 / vec3(12.92f));
    let _e142 = (*c);
    hi = pow(((_e142 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e147 = hi;
    let _e148 = lo;
    let _e149 = cutoff;
    return mix(_e147, _e148, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e149));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e137 = (*role);
    let _e139 = (*role);
    let _e144 = unnamed.packed_indices[(_e137 / 4u)][(_e139 % 4u)];
    let _e147 = (*role);
    let _e149 = (*role);
    let _e154 = unnamed.packed_indices[(_e147 / 4u)][(_e149 % 4u)];
    let _e159 = (*uv);
    let _e160 = textureSample(wired_bindless_images[(_e144 & 4095u)], wired_bindless_samplers[((_e154 >> bitcast<u32>(12i)) & 255u)], _e159);
    c_1 = _e160;
    let _e161 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e161))) == 0i) {
        let _e166 = c_1;
        param = _e166.xyz;
        let _e168 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e168.x;
        c_1[1u] = _e168.y;
        c_1[2u] = _e168.z;
    }
    let _e175 = (*slot);
    if (lightmap_slot == (_e175 + 1i)) {
        let _e178 = c_1;
        param_1 = _e178.xyz;
        let _e180 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e180.x;
        c_1[1u] = _e180.y;
        c_1[2u] = _e180.z;
    }
    let _e187 = c_1;
    return _e187;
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
    var phi_687_: bool;

    let _e199 = (*lower);
    lo_1 = _e199.xyz;
    let _e201 = (*upper);
    hi_1 = _e201.xyz;
    let _e203 = (*ray);
    let _e206 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e203)) / max(abs(_e206), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e210 = lo_1;
    let _e211 = (*eye);
    let _e213 = inv;
    a = ((_e210 - _e211) * _e213);
    let _e215 = hi_1;
    let _e216 = (*eye);
    let _e218 = inv;
    b = ((_e215 - _e216) * _e218);
    let _e220 = a;
    let _e221 = b;
    nearT = min(_e220, _e221);
    let _e223 = a;
    let _e224 = b;
    farT = max(_e223, _e224);
    let _e227 = nearT[0u];
    let _e229 = nearT[1u];
    let _e231 = nearT[2u];
    enter = max(0f, max(_e227, max(_e229, _e231)));
    let _e236 = farT[0u];
    let _e238 = farT[1u];
    let _e240 = farT[2u];
    leave = min(1f, min(_e236, min(_e238, _e240)));
    let _e244 = leave;
    let _e245 = enter;
    if (_e244 <= _e245) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e248 = (*lower)[3u];
    let _e250 = scale;
    p = floor((vec4(_e248) / _e250));
    let _e254 = (*upper)[3u];
    let _e256 = scale;
    q = floor((vec4(_e254) / _e256));
    let _e259 = p;
    let _e260 = p;
    p = ((_e259 - (floor((_e260 / vec4(64f))) * 64f)) / vec4(63f));
    let _e268 = q;
    let _e269 = q;
    q = ((_e268 - (floor((_e269 / vec4(64f))) * 64f)) / vec4(63f));
    let _e277 = hi_1;
    let _e278 = lo_1;
    extent = ((_e277 - _e278) + vec3<f32>(0f, 0f, 128f));
    let _e281 = lo_1;
    let _e282 = p;
    let _e284 = extent;
    lightA = (_e281 + (_e282.xyz * _e284));
    let _e287 = lo_1;
    let _e288 = q;
    let _e290 = extent;
    lightB = (_e287 + (_e288.xyz * _e290));
    let _e294 = hi_1[2u];
    let _e296 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e294 - _e296) * 0.4f)));
    let _e301 = (*ray);
    distanceToSurface = max(length(_e301), 0.0001f);
    let _e304 = (*ray);
    let _e305 = distanceToSurface;
    direction = (_e304 / vec3(_e305));
    let _e308 = leave;
    let _e309 = enter;
    strideT = ((_e308 - _e309) * 0.25f);
    let _e312 = distanceToSurface;
    let _e313 = strideT;
    let _e315 = (*extinction);
    stepStops = ((_e312 * _e313) * _e315);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e317 = lo_1;
    let _e318 = (*lamp);
    let _e321 = (*lamp)[3u];
    gridLo = max(_e317, (_e318.xyz - vec3(_e321)));
    let _e325 = hi_1;
    let _e326 = (*lamp);
    let _e329 = (*lamp)[3u];
    gridHi = min(_e325, (_e326.xyz + vec3(_e329)));
    let _e333 = gridHi;
    let _e334 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e333 - _e334), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e338 = i;
        if (_e338 < 4i) {
            let _e340 = (*eye);
            let _e341 = (*ray);
            let _e342 = enter;
            let _e343 = i;
            let _e346 = strideT;
            pos = (_e340 + (_e341 * (_e342 + ((f32(_e343) + 0.5f) * _e346))));
            let _e352 = hi_1[2u];
            let _e354 = pos[2u];
            height = max((_e352 - _e354), 0f);
            let _e357 = pos;
            fold = sin(dot(_e357, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e360 = fold;
            let _e361 = pos;
            let _e363 = fold;
            strata = (_e360 * sin((dot(_e361, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e363)));
            let _e367 = height;
            let _e368 = strata;
            layer = max(0f, (_e367 * (1f + (0.32f * _e368))));
            let _e373 = edge;
            let _e374 = layer;
            let _e376 = height;
            let _e382 = strata;
            density = ((smoothstep(0f, _e373, _e374) * (0.78f + (0.42f * min((_e376 / 64f), 1f)))) * (1f + (0.22f * _e382)));
            let _e386 = transmission;
            let _e387 = stepStops;
            let _e389 = density;
            nextT = (_e386 * exp2((-(_e387) * _e389)));
            let _e393 = lightA;
            let _e394 = pos;
            da = (_e393 - _e394);
            let _e396 = lightB;
            let _e397 = pos;
            db = (_e396 - _e397);
            let _e399 = da;
            let _e400 = da;
            fallA = (16384f / (16384f + dot(_e399, _e400)));
            let _e404 = db;
            let _e405 = db;
            fallB = (16384f / (16384f + dot(_e404, _e405)));
            let _e410 = p[3u];
            let _e411 = fallA;
            let _e413 = direction;
            let _e414 = da;
            let _e417 = fallA;
            let _e424 = q[3u];
            let _e425 = fallB;
            let _e427 = direction;
            let _e428 = db;
            let _e431 = fallB;
            direct = (((_e410 * _e411) * (1f + (((0.65f * dot(_e413, _e414)) * sqrt(_e417)) / 128f))) + ((_e424 * _e425) * (1f + (((0.65f * dot(_e427, _e428)) * sqrt(_e431)) / 128f))));
            let _e439 = p[3u];
            let _e441 = q[3u];
            let _e445 = direct;
            source = ((1f - (0.12f * max(_e439, _e441))) + (1.1f * _e445));
            let _e448 = transmission;
            let _e449 = nextT;
            let _e451 = source;
            let _e453 = scatter;
            scatter = (_e453 + ((_e448 - _e449) * _e451));
            let _e455 = (*lamp);
            let _e457 = pos;
            toLamp = (_e455.xyz - _e457);
            let _e459 = toLamp;
            let _e460 = toLamp;
            d2_ = dot(_e459, _e460);
            let _e463 = (*lamp)[3u];
            let _e464 = (_e463 > 0f);
            phi_687_ = _e464;
            if _e464 {
                let _e465 = d2_;
                let _e467 = (*lamp)[3u];
                let _e469 = (*lamp)[3u];
                phi_687_ = (_e465 < (_e467 * _e469));
            }
            let _e473 = phi_687_;
            if _e473 {
                let _e474 = pos;
                let _e475 = gridLo;
                let _e477 = gridScale;
                uv_1 = clamp((((_e474 - _e475) * _e477) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e481 = uv_1;
                cell = min(floor(_e481), vec3<f32>(6f, 6f, 1f));
                let _e484 = uv_1;
                let _e485 = cell;
                w_1 = (_e484 - _e485);
                let _e488 = cell[0u];
                x = i32(_e488);
                let _e490 = x;
                if (_e490 < 4i) {
                    let _e492 = x;
                    let _e495 = (*maskA)[(_e492 & 3i)];
                    local = _e495;
                } else {
                    let _e496 = x;
                    let _e499 = (*maskB)[(_e496 & 3i)];
                    local = _e499;
                }
                let _e500 = local;
                a0_ = _e500;
                let _e501 = x;
                if (_e501 < 3i) {
                    let _e503 = x;
                    let _e507 = (*maskA)[((_e503 + 1i) & 3i)];
                    local_1 = _e507;
                } else {
                    let _e508 = x;
                    let _e512 = (*maskB)[((_e508 + 1i) & 3i)];
                    local_1 = _e512;
                }
                let _e513 = local_1;
                a1_ = _e513;
                let _e514 = a0_;
                let _e515 = a1_;
                let _e516 = a0_;
                let _e517 = a1_;
                let _e520 = cell[1u];
                let _e523 = cell[2u];
                packedBits = ((vec4<f32>(_e514, _e515, _e516, _e517) * exp2((-(_e520) - (8f * _e523)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e529 = packedBits;
                bits = floor(_e529);
                let _e531 = bits;
                shifted = floor((_e531 * 0.5f));
                let _e534 = bits;
                let _e535 = shifted;
                let _e538 = shifted;
                let _e539 = shifted;
                let _e545 = w_1[1u];
                vis = mix((_e534 - (_e535 * 2f)), (_e538 - (floor((_e539 * 0.5f)) * 2f)), vec4(_e545));
                let _e548 = vis;
                let _e550 = vis;
                let _e553 = w_1[0u];
                slices = mix(_e548.xz, _e550.yw, vec2(_e553));
                let _e557 = slices[0u];
                let _e559 = slices[1u];
                let _e561 = w_1[2u];
                visibility = mix(_e557, _e559, _e561);
                let _e563 = d2_;
                let _e565 = (*lamp)[3u];
                let _e567 = (*lamp)[3u];
                radial = (1f - (_e563 / (_e565 * _e567)));
                let _e571 = direction;
                let _e572 = toLamp;
                let _e574 = d2_;
                mu = (dot(_e571, _e572) / sqrt((_e574 + 64f)));
                let _e578 = mu;
                denom = (1.2025f - (0.9f * _e578));
                let _e581 = denom;
                let _e582 = denom;
                phase = (0.7975f / (_e581 * sqrt(_e582)));
                let _e586 = transmission;
                let _e587 = nextT;
                let _e589 = visibility;
                let _e591 = radial;
                let _e593 = radial;
                let _e595 = phase;
                let _e597 = shaft;
                shaft = (_e597 + (((((_e586 - _e587) * _e589) * _e591) * _e593) * _e595));
            }
            let _e599 = nextT;
            transmission = _e599;
            continue;
        } else {
            break;
        }
        continuing {
            let _e600 = i;
            i = (_e600 + 1i);
        }
    }
    let _e602 = transmission;
    let _e603 = scatter;
    let _e604 = shaft;
    return vec3<f32>(_e602, _e603, _e604);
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
    var screenUV: vec2<f32>;
    var sceneDepth: f32;
    var fragDepth: f32;
    var depthDiff: f32;
    var fadeFactor: f32;
    var phi_1145_: bool;

    let _e171 = unnamed.fogEyeT[3u];
    if (_e171 > 0f) {
        let _e173 = fog_tex_coord_1;
        let _e175 = unnamed.fogEyeT;
        let _e179 = unnamed.fogEyeT;
        param_2 = _e179.xyz;
        param_3 = (_e173 - _e175.xyz);
        let _e182 = unnamed.fogDistanceVector;
        param_4 = _e182;
        let _e184 = unnamed.fogDepthVector;
        param_5 = _e184;
        let _e187 = unnamed.fogEyeT[3u];
        param_6 = _e187;
        let _e189 = unnamed.fogLamp;
        param_7 = _e189;
        let _e191 = unnamed.fogMaskA;
        param_8 = _e191;
        let _e193 = unnamed.fogMaskB;
        param_9 = _e193;
        let _e194 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e194;
        let _e196 = transfer[0u];
        opacity = (1f - _e196);
        let _e199 = unnamed.fogColor;
        let _e202 = transfer[1u];
        let _e205 = unnamed.fogRgb;
        let _e208 = transfer[2u];
        let _e211 = opacity;
        let _e214 = (((_e199.xyz * _e202) + (_e205.xyz * _e208)) / vec3(max(_e211, 0.000001f)));
        let _e215 = opacity;
        let _e218 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e214.x, _e214.y, _e214.z, (_e215 * _e218));
    } else {
        let _e227 = unnamed.packed_indices[0i][3u];
        let _e233 = unnamed.packed_indices[0i][3u];
        let _e238 = fog_tex_coord_1;
        let _e240 = textureSample(wired_bindless_images[(_e227 & 4095u)], wired_bindless_samplers[((_e233 >> bitcast<u32>(12i)) & 255u)], _e238.xy);
        let _e242 = unnamed.fogColor;
        fog = (_e240 * _e242);
    }
    let _e244 = frag_color0In_1;
    param_10 = _e244.xyz;
    let _e246 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e248 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e246.x, _e246.y, _e246.z, _e248);
    param_11 = 0u;
    let _e253 = frag_tex_coord0_1;
    param_12 = _e253;
    param_13 = 0i;
    let _e254 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e254;
    let _e255 = sampledColor0_;
    let _e256 = frag_color0_;
    color0_ = (_e255 * _e256);
    let _e260 = unnamed.emissionRadiance[3u];
    if (_e260 == 1f) {
        let _e264 = unnamed._pad_to_fog_light[13i];
        let _e265 = _e264.xyz;
        let _e268 = unnamed._pad_to_fog_light[14i];
        let _e269 = _e268.xyz;
        let _e272 = unnamed._pad_to_fog_light[15i];
        let _e273 = _e272.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e265.x, _e265.y, _e265.z), vec3<f32>(_e269.x, _e269.y, _e269.z), vec3<f32>(_e273.x, _e273.y, _e273.z));
        let _e287 = basis;
        let _e288 = modelPosition_1;
        position_1 = (_e287 * _e288);
        let _e290 = position_1;
        let _e291 = dpdx(_e290);
        let _e292 = position_1;
        let _e293 = dpdy(_e292);
        n = cross(_e291, _e293);
        let _e295 = n;
        let _e296 = n;
        let _e300 = n;
        n = (_e300 * inverseSqrt(max(dot(_e295, _e296), 0.00000000000000000001f)));
        let _e302 = n;
        let _e305 = unnamed._pad_to_fog_light[16i];
        let _e307 = position_1;
        if (dot(_e302, (_e305.xyz - _e307)) < 0f) {
            let _e311 = n;
            n = -(_e311);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i_1 = 1i;
        loop {
            let _e313 = i_1;
            if (_e313 < 13i) {
                let _e315 = i_1;
                let _e319 = unnamed._pad_to_fog_light[_e315][3u];
                if (_e319 <= 0f) {
                    break;
                }
                let _e321 = i_1;
                let _e322 = i_1;
                let _e324 = i_1;
                let _e328 = unnamed._pad_to_fog_light[_e321];
                param_14 = _e328;
                let _e331 = unnamed._pad_to_fog_light[(_e322 + 1i)];
                param_15 = _e331.xyz;
                let _e335 = unnamed._pad_to_fog_light[(_e324 + 2i)];
                param_16 = _e335.xyz;
                let _e337 = position_1;
                param_17 = _e337;
                let _e338 = n;
                param_18 = _e338;
                let _e339 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_14), (&param_15), (&param_16), (&param_17), (&param_18));
                let _e340 = gi;
                gi = (_e340 + _e339);
                continue;
            } else {
                break;
            }
            continuing {
                let _e342 = i_1;
                i_1 = (_e342 + 3i);
            }
        }
        let _e344 = sampledColor0_;
        let _e346 = gi;
        let _e350 = gi[3u];
        let _e354 = color0_;
        let _e356 = (_e354.xyz + ((_e344.xyz * _e346.xyz) / vec3(max(1f, _e350))));
        color0_[0u] = _e356.x;
        color0_[1u] = _e356.y;
        color0_[2u] = _e356.z;
    }
    let _e363 = color0_;
    base = _e363;
    if override_type_5_ {
        let _e365 = color0_[3u];
        if (_e365 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_1 {
            let _e368 = color0_[3u];
            if (_e368 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_2 {
                let _e371 = color0_[3u];
                if (_e371 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e373 = color0_;
    base = _e373;
    phi_1145_ = override_type_5_3;
    if override_type_5_3 {
        let _e375 = unnamed.worldLightParams;
        phi_1145_ = any((_e375.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e380 = phi_1145_;
    if _e380 {
        let _e383 = unnamed.worldLightParams[1u];
        wetness = clamp(_e383, 0f, 1f);
        let _e387 = unnamed.worldLightParams[2u];
        frost = clamp(_e387, 0f, 1f);
        let _e389 = base;
        luminance = dot(_e389.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e392 = wetness;
        let _e394 = base;
        let _e396 = (_e394.xyz * mix(1f, 0.82f, _e392));
        base[0u] = _e396.x;
        base[1u] = _e396.y;
        base[2u] = _e396.z;
        let _e403 = base;
        let _e405 = luminance;
        let _e407 = luminance;
        let _e409 = luminance;
        let _e411 = frost;
        let _e414 = mix(_e403.xyz, vec3<f32>((_e405 * 0.88f), (_e407 * 0.94f), _e409), vec3((_e411 * 0.55f)));
        base[0u] = _e414.x;
        base[1u] = _e414.y;
        base[2u] = _e414.z;
    }
    let _e423 = unnamed.materialFactors[0u];
    if (_e423 >= 0f) {
        let _e426 = unnamed.materialBaseColor;
        let _e427 = base;
        base = (_e427 * _e426);
    }
    let _e429 = color0_;
    let _e432 = unnamed.emissionRadiance;
    let _e435 = base;
    let _e437 = (_e435.xyz + (_e429.xyz * _e432.xyz));
    base[0u] = _e437.x;
    base[1u] = _e437.y;
    base[2u] = _e437.z;
    let _e444 = wired_advanced_fog_enabled_u0028_();
    if _e444 {
        let _e445 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e445;
        if override_type_5_4 {
            let _e446 = fogAmount;
            let _e448 = base;
            let _e450 = (_e448.xyz * (1f - _e446));
            base[0u] = _e450.x;
            base[1u] = _e450.y;
            base[2u] = _e450.z;
        } else {
            if override_type_5_5 {
                let _e457 = fogAmount;
                let _e459 = base;
                base = (_e459 * (1f - _e457));
            } else {
                if override_type_5_6 {
                    let _e461 = fogAmount;
                    let _e464 = base[3u];
                    base[3u] = (_e464 * (1f - _e461));
                } else {
                    let _e467 = base;
                    let _e470 = unnamed.advancedFogColorDensity;
                    let _e472 = fogAmount;
                    let _e474 = mix(_e467.xyz, _e470.xyz, vec3(_e472));
                    base[0u] = _e474.x;
                    base[1u] = _e474.y;
                    base[2u] = _e474.z;
                }
            }
        }
    } else {
        if override_type_5_7 {
            let _e481 = base;
            let _e484 = fog[3u];
            let _e486 = (_e481.xyz * (1f - _e484));
            base[0u] = _e486.x;
            base[1u] = _e486.y;
            base[2u] = _e486.z;
        } else {
            if override_type_5_8 {
                let _e493 = base;
                let _e495 = fog[3u];
                base = (_e493 * (1f - _e495));
            } else {
                if override_type_5_9 {
                    let _e499 = base[3u];
                    let _e501 = fog[3u];
                    base[3u] = (_e499 * (1f - _e501));
                } else {
                    let _e505 = base;
                    let _e506 = fog;
                    let _e508 = fog[3u];
                    base = mix(_e505, _e506, vec4(_e508));
                }
            }
        }
    }
    if override_type_5_10 {
        let _e512 = base[3u];
        if (_e512 == 0f) {
            discard;
        }
    } else {
        if override_type_5_11 {
            let _e514 = base;
            let _e516 = base;
            if (dot(_e514.xyz, _e516.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e520 = gl_FragCoord_1;
    let _e525 = unnamed.packed_indices[1i][0u];
    let _e531 = unnamed.packed_indices[1i][0u];
    let _e536 = textureDimensions(wired_bindless_images[(_e525 & 4095u)], 0i);
    screenUV = (_e520.xy / vec2<f32>(vec2<i32>(_e536)));
    let _e543 = unnamed.packed_indices[1i][0u];
    let _e549 = unnamed.packed_indices[1i][0u];
    let _e554 = screenUV;
    let _e555 = textureSample(wired_bindless_images[(_e543 & 4095u)], wired_bindless_samplers[((_e549 >> bitcast<u32>(12i)) & 255u)], _e554);
    sceneDepth = _e555.x;
    let _e558 = gl_FragCoord_1[2u];
    fragDepth = _e558;
    let _e559 = fragDepth;
    let _e560 = sceneDepth;
    depthDiff = (_e559 - _e560);
    let _e563 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e563);
    let _e565 = fadeFactor;
    let _e567 = base[3u];
    base[3u] = (_e567 * _e565);
    let _e570 = fadeFactor;
    let _e571 = base;
    let _e573 = (_e571.xyz * _e570);
    base[0u] = _e573.x;
    base[1u] = _e573.y;
    base[2u] = _e573.z;
    let _e580 = base;
    out_color = _e580;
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
