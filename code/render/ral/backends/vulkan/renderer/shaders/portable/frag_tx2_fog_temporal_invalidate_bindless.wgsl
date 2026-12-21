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
override override_type_6_2: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_3: bool = (acff == 1i);
override override_type_6_4: bool = (acff == 2i);
override override_type_6_5: bool = (acff == 3i);
override override_type_6_6: bool = (acff == 1i);
override override_type_6_7: bool = (acff == 2i);
override override_type_6_8: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_9: bool = (discard_mode == 1i);
override override_type_6_10: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e134 = (*sceneColor)[0u];
    let _e136 = (*sceneColor)[1u];
    let _e138 = (*sceneColor)[2u];
    let _e143 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e134, max(_e136, _e138)), 0f, 1f), 0f, 0f, clamp(_e143, 0f, 1f));
    return;
}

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
            phi_672_ = _e464;
            if _e464 {
                let _e465 = d2_;
                let _e467 = (*lamp)[3u];
                let _e469 = (*lamp)[3u];
                phi_672_ = (_e465 < (_e467 * _e469));
            }
            let _e473 = phi_672_;
            if _e473 {
                let _e474 = pos;
                let _e475 = gridLo;
                let _e477 = gridScale;
                uv_1 = clamp((((_e474 - _e475) * _e477) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e481 = uv_1;
                cell = min(floor(_e481), vec3<f32>(6f, 6f, 1f));
                let _e484 = uv_1;
                let _e485 = cell;
                w = (_e484 - _e485);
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
                let _e545 = w[1u];
                vis = mix((_e534 - (_e535 * 2f)), (_e538 - (floor((_e539 * 0.5f)) * 2f)), vec4(_e545));
                let _e548 = vis;
                let _e550 = vis;
                let _e553 = w[0u];
                slices = mix(_e548.xz, _e550.yw, vec2(_e553));
                let _e557 = slices[0u];
                let _e559 = slices[1u];
                let _e561 = w[2u];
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
    var sampledColor1_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var sampledColor2_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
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
    var fogAmount: f32;
    var param_20: f32;
    var param_21: vec4<f32>;
    var phi_1074_: bool;

    let _e172 = unnamed.fogEyeT[3u];
    if (_e172 > 0f) {
        let _e174 = fog_tex_coord_1;
        let _e176 = unnamed.fogEyeT;
        let _e180 = unnamed.fogEyeT;
        param_2 = _e180.xyz;
        param_3 = (_e174 - _e176.xyz);
        let _e183 = unnamed.fogDistanceVector;
        param_4 = _e183;
        let _e185 = unnamed.fogDepthVector;
        param_5 = _e185;
        let _e188 = unnamed.fogEyeT[3u];
        param_6 = _e188;
        let _e190 = unnamed.fogLamp;
        param_7 = _e190;
        let _e192 = unnamed.fogMaskA;
        param_8 = _e192;
        let _e194 = unnamed.fogMaskB;
        param_9 = _e194;
        let _e195 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e195;
        let _e197 = transfer[0u];
        opacity = (1f - _e197);
        let _e200 = unnamed.fogColor;
        let _e203 = transfer[1u];
        let _e206 = unnamed.fogRgb;
        let _e209 = transfer[2u];
        let _e212 = opacity;
        let _e215 = (((_e200.xyz * _e203) + (_e206.xyz * _e209)) / vec3(max(_e212, 0.000001f)));
        let _e216 = opacity;
        let _e219 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e215.x, _e215.y, _e215.z, (_e216 * _e219));
    } else {
        let _e228 = unnamed.packed_indices[0i][3u];
        let _e234 = unnamed.packed_indices[0i][3u];
        let _e239 = fog_tex_coord_1;
        let _e241 = textureSample(wired_bindless_images[(_e228 & 4095u)], wired_bindless_samplers[((_e234 >> bitcast<u32>(12i)) & 255u)], _e239.xy);
        let _e243 = unnamed.fogColor;
        fog = (_e241 * _e243);
    }
    let _e245 = frag_color0In_1;
    param_10 = _e245.xyz;
    let _e247 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e249 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e247.x, _e247.y, _e247.z, _e249);
    param_11 = 0u;
    let _e254 = frag_tex_coord0_1;
    param_12 = _e254;
    param_13 = 0i;
    let _e255 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e255;
    param_14 = 1u;
    let _e256 = frag_tex_coord1_1;
    param_15 = _e256;
    param_16 = 1i;
    let _e257 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e257;
    param_17 = 2u;
    let _e258 = frag_tex_coord2_1;
    param_18 = _e258;
    param_19 = 2i;
    let _e259 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor2_ = _e259;
    let _e260 = sampledColor0_;
    let _e261 = frag_color0_;
    color0_ = (_e260 * _e261);
    if override_type_6_ {
        let _e263 = sampledColor1_;
        color1_ = _e263;
        let _e264 = sampledColor2_;
        color2_ = _e264;
        let _e265 = color0_;
        let _e267 = color1_;
        let _e270 = color2_;
        let _e272 = ((_e265.xyz + _e267.xyz) + _e270.xyz);
        let _e274 = color0_[3u];
        let _e276 = color1_[3u];
        let _e279 = color2_[3u];
        base = vec4<f32>(_e272.x, _e272.y, _e272.z, ((_e274 * _e276) * _e279));
    } else {
        if override_type_6_1 {
            let _e285 = sampledColor1_;
            let _e286 = frag_color0_;
            color1_1 = (_e285 * _e286);
            let _e288 = sampledColor2_;
            let _e289 = frag_color0_;
            color2_1 = (_e288 * _e289);
            let _e291 = color0_;
            let _e293 = color1_1;
            let _e296 = color2_1;
            let _e298 = ((_e291.xyz + _e293.xyz) + _e296.xyz);
            let _e300 = color0_[3u];
            let _e302 = color1_1[3u];
            let _e305 = color2_1[3u];
            base = vec4<f32>(_e298.x, _e298.y, _e298.z, ((_e300 * _e302) * _e305));
        } else {
            let _e311 = sampledColor1_;
            color1_2 = _e311;
            let _e312 = sampledColor2_;
            color2_2 = _e312;
            let _e313 = color0_;
            let _e315 = color1_2;
            let _e318 = color2_2;
            let _e320 = ((_e313.xyz * _e315.xyz) * _e318.xyz);
            base[0u] = _e320.x;
            base[1u] = _e320.y;
            base[2u] = _e320.z;
            let _e328 = color0_[3u];
            let _e330 = color1_2[3u];
            let _e333 = color2_2[3u];
            base[3u] = ((_e328 * _e330) * _e333);
        }
    }
    phi_1074_ = override_type_6_2;
    if override_type_6_2 {
        let _e337 = unnamed.worldLightParams;
        phi_1074_ = any((_e337.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e342 = phi_1074_;
    if _e342 {
        let _e345 = unnamed.worldLightParams[1u];
        wetness = clamp(_e345, 0f, 1f);
        let _e349 = unnamed.worldLightParams[2u];
        frost = clamp(_e349, 0f, 1f);
        let _e351 = base;
        luminance = dot(_e351.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e354 = wetness;
        let _e356 = base;
        let _e358 = (_e356.xyz * mix(1f, 0.82f, _e354));
        base[0u] = _e358.x;
        base[1u] = _e358.y;
        base[2u] = _e358.z;
        let _e365 = base;
        let _e367 = luminance;
        let _e369 = luminance;
        let _e371 = luminance;
        let _e373 = frost;
        let _e376 = mix(_e365.xyz, vec3<f32>((_e367 * 0.88f), (_e369 * 0.94f), _e371), vec3((_e373 * 0.55f)));
        base[0u] = _e376.x;
        base[1u] = _e376.y;
        base[2u] = _e376.z;
    }
    let _e385 = unnamed.materialFactors[0u];
    if (_e385 >= 0f) {
        let _e388 = unnamed.materialBaseColor;
        let _e389 = base;
        base = (_e389 * _e388);
    }
    let _e391 = color0_;
    let _e394 = unnamed.emissionRadiance;
    let _e397 = base;
    let _e399 = (_e397.xyz + (_e391.xyz * _e394.xyz));
    base[0u] = _e399.x;
    base[1u] = _e399.y;
    base[2u] = _e399.z;
    let _e406 = wired_advanced_fog_enabled_u0028_();
    if _e406 {
        let _e407 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e407;
        if override_type_6_3 {
            let _e408 = fogAmount;
            let _e410 = base;
            let _e412 = (_e410.xyz * (1f - _e408));
            base[0u] = _e412.x;
            base[1u] = _e412.y;
            base[2u] = _e412.z;
        } else {
            if override_type_6_4 {
                let _e419 = fogAmount;
                let _e421 = base;
                base = (_e421 * (1f - _e419));
            } else {
                if override_type_6_5 {
                    let _e423 = fogAmount;
                    let _e426 = base[3u];
                    base[3u] = (_e426 * (1f - _e423));
                } else {
                    let _e429 = base;
                    let _e432 = unnamed.advancedFogColorDensity;
                    let _e434 = fogAmount;
                    let _e436 = mix(_e429.xyz, _e432.xyz, vec3(_e434));
                    base[0u] = _e436.x;
                    base[1u] = _e436.y;
                    base[2u] = _e436.z;
                }
            }
        }
    } else {
        if override_type_6_6 {
            let _e443 = base;
            let _e446 = fog[3u];
            let _e448 = (_e443.xyz * (1f - _e446));
            base[0u] = _e448.x;
            base[1u] = _e448.y;
            base[2u] = _e448.z;
        } else {
            if override_type_6_7 {
                let _e455 = base;
                let _e457 = fog[3u];
                base = (_e455 * (1f - _e457));
            } else {
                if override_type_6_8 {
                    let _e461 = base[3u];
                    let _e463 = fog[3u];
                    base[3u] = (_e461 * (1f - _e463));
                } else {
                    let _e467 = base;
                    let _e468 = fog;
                    let _e470 = fog[3u];
                    base = mix(_e467, _e468, vec4(_e470));
                }
            }
        }
    }
    if override_type_6_9 {
        let _e474 = base[3u];
        if (_e474 == 0f) {
            discard;
        }
    } else {
        if override_type_6_10 {
            let _e476 = base;
            let _e478 = base;
            if (dot(_e476.xyz, _e478.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e482 = base;
    out_color = _e482;
    param_20 = 1f;
    let _e483 = base;
    param_21 = _e483;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
