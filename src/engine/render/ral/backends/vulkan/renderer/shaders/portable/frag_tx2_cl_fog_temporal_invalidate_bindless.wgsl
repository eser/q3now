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
var<private> frag_color2In_1: vec4<f32>;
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
    let _e142 = (*sceneColor)[0u];
    let _e144 = (*sceneColor)[1u];
    let _e146 = (*sceneColor)[2u];
    let _e151 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e142, max(_e144, _e146)), 0f, 1f), 0f, 0f, clamp(_e151, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e142 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e142 + 0.5f));
    let _e147 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e149 = fogType;
    let _e152 = fogType;
    return (((_e147 > 0.5f) && (_e149 >= 1i)) && (_e152 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e142 = wired_advanced_fog_enabled_u0028_();
    if !(_e142) {
        return 0f;
    }
    let _e145 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e145, 0.000001f));
    let _e150 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e150 + 0.5f));
    let _e153 = fogType_1;
    if (_e153 == 1i) {
        let _e157 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e157 <= 0f) {
            return 0f;
        }
        let _e159 = viewDepth;
        let _e162 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e159 / _e162), 0f, 1f);
    }
    let _e167 = unnamed.advancedFogColorDensity[3u];
    let _e169 = viewDepth;
    opticalDepth = (max(_e167, 0f) * _e169);
    let _e171 = fogType_1;
    if (_e171 == 2i) {
        let _e173 = opticalDepth;
        return clamp((1f - exp(-(_e173))), 0f, 1f);
    }
    let _e178 = opticalDepth;
    let _e179 = opticalDepth;
    return clamp((1f - exp(-((_e178 * _e179)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e142 = (*rgb);
    let _e145 = unnamed.worldLightParams[0u];
    boosted = (_e142 * _e145);
    let _e148 = boosted[0u];
    let _e150 = boosted[1u];
    let _e152 = boosted[2u];
    peak = max(_e148, max(_e150, _e152));
    let _e155 = peak;
    if (_e155 > 1f) {
        let _e157 = peak;
        let _e158 = boosted;
        boosted = (_e158 / vec3(_e157));
    }
    let _e161 = boosted;
    return _e161;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e143 = (*c);
    (*c) = max(_e143, vec3<f32>(0f, 0f, 0f));
    let _e145 = (*c);
    cutoff = (_e145 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e147 = (*c);
    lo = (_e147 / vec3(12.92f));
    let _e150 = (*c);
    hi = pow(((_e150 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e155 = hi;
    let _e156 = lo;
    let _e157 = cutoff;
    return mix(_e155, _e156, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e157));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e145 = (*role);
    let _e147 = (*role);
    let _e152 = unnamed.packed_indices[(_e145 / 4u)][(_e147 % 4u)];
    let _e155 = (*role);
    let _e157 = (*role);
    let _e162 = unnamed.packed_indices[(_e155 / 4u)][(_e157 % 4u)];
    let _e167 = (*uv);
    let _e168 = textureSample(wired_bindless_images[(_e152 & 4095u)], wired_bindless_samplers[((_e162 >> bitcast<u32>(12i)) & 255u)], _e167);
    c_1 = _e168;
    let _e169 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e169))) == 0i) {
        let _e174 = c_1;
        param = _e174.xyz;
        let _e176 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e176.x;
        c_1[1u] = _e176.y;
        c_1[2u] = _e176.z;
    }
    let _e183 = (*slot);
    if (lightmap_slot == (_e183 + 1i)) {
        let _e186 = c_1;
        param_1 = _e186.xyz;
        let _e188 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e188.x;
        c_1[1u] = _e188.y;
        c_1[2u] = _e188.z;
    }
    let _e195 = c_1;
    return _e195;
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

    let _e207 = (*lower);
    lo_1 = _e207.xyz;
    let _e209 = (*upper);
    hi_1 = _e209.xyz;
    let _e211 = (*ray);
    let _e214 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e211)) / max(abs(_e214), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e218 = lo_1;
    let _e219 = (*eye);
    let _e221 = inv;
    a = ((_e218 - _e219) * _e221);
    let _e223 = hi_1;
    let _e224 = (*eye);
    let _e226 = inv;
    b = ((_e223 - _e224) * _e226);
    let _e228 = a;
    let _e229 = b;
    nearT = min(_e228, _e229);
    let _e231 = a;
    let _e232 = b;
    farT = max(_e231, _e232);
    let _e235 = nearT[0u];
    let _e237 = nearT[1u];
    let _e239 = nearT[2u];
    enter = max(0f, max(_e235, max(_e237, _e239)));
    let _e244 = farT[0u];
    let _e246 = farT[1u];
    let _e248 = farT[2u];
    leave = min(1f, min(_e244, min(_e246, _e248)));
    let _e252 = leave;
    let _e253 = enter;
    if (_e252 <= _e253) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e256 = (*lower)[3u];
    let _e258 = scale;
    p = floor((vec4(_e256) / _e258));
    let _e262 = (*upper)[3u];
    let _e264 = scale;
    q = floor((vec4(_e262) / _e264));
    let _e267 = p;
    let _e268 = p;
    p = ((_e267 - (floor((_e268 / vec4(64f))) * 64f)) / vec4(63f));
    let _e276 = q;
    let _e277 = q;
    q = ((_e276 - (floor((_e277 / vec4(64f))) * 64f)) / vec4(63f));
    let _e285 = hi_1;
    let _e286 = lo_1;
    extent = ((_e285 - _e286) + vec3<f32>(0f, 0f, 128f));
    let _e289 = lo_1;
    let _e290 = p;
    let _e292 = extent;
    lightA = (_e289 + (_e290.xyz * _e292));
    let _e295 = lo_1;
    let _e296 = q;
    let _e298 = extent;
    lightB = (_e295 + (_e296.xyz * _e298));
    let _e302 = hi_1[2u];
    let _e304 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e302 - _e304) * 0.4f)));
    let _e309 = (*ray);
    distanceToSurface = max(length(_e309), 0.0001f);
    let _e312 = (*ray);
    let _e313 = distanceToSurface;
    direction = (_e312 / vec3(_e313));
    let _e316 = leave;
    let _e317 = enter;
    strideT = ((_e316 - _e317) * 0.25f);
    let _e320 = distanceToSurface;
    let _e321 = strideT;
    let _e323 = (*extinction);
    stepStops = ((_e320 * _e321) * _e323);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e325 = lo_1;
    let _e326 = (*lamp);
    let _e329 = (*lamp)[3u];
    gridLo = max(_e325, (_e326.xyz - vec3(_e329)));
    let _e333 = hi_1;
    let _e334 = (*lamp);
    let _e337 = (*lamp)[3u];
    gridHi = min(_e333, (_e334.xyz + vec3(_e337)));
    let _e341 = gridHi;
    let _e342 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e341 - _e342), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e346 = i;
        if (_e346 < 4i) {
            let _e348 = (*eye);
            let _e349 = (*ray);
            let _e350 = enter;
            let _e351 = i;
            let _e354 = strideT;
            pos = (_e348 + (_e349 * (_e350 + ((f32(_e351) + 0.5f) * _e354))));
            let _e360 = hi_1[2u];
            let _e362 = pos[2u];
            height = max((_e360 - _e362), 0f);
            let _e365 = pos;
            fold = sin(dot(_e365, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e368 = fold;
            let _e369 = pos;
            let _e371 = fold;
            strata = (_e368 * sin((dot(_e369, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e371)));
            let _e375 = height;
            let _e376 = strata;
            layer = max(0f, (_e375 * (1f + (0.32f * _e376))));
            let _e381 = edge;
            let _e382 = layer;
            let _e384 = height;
            let _e390 = strata;
            density = ((smoothstep(0f, _e381, _e382) * (0.78f + (0.42f * min((_e384 / 64f), 1f)))) * (1f + (0.22f * _e390)));
            let _e394 = transmission;
            let _e395 = stepStops;
            let _e397 = density;
            nextT = (_e394 * exp2((-(_e395) * _e397)));
            let _e401 = lightA;
            let _e402 = pos;
            da = (_e401 - _e402);
            let _e404 = lightB;
            let _e405 = pos;
            db = (_e404 - _e405);
            let _e407 = da;
            let _e408 = da;
            fallA = (16384f / (16384f + dot(_e407, _e408)));
            let _e412 = db;
            let _e413 = db;
            fallB = (16384f / (16384f + dot(_e412, _e413)));
            let _e418 = p[3u];
            let _e419 = fallA;
            let _e421 = direction;
            let _e422 = da;
            let _e425 = fallA;
            let _e432 = q[3u];
            let _e433 = fallB;
            let _e435 = direction;
            let _e436 = db;
            let _e439 = fallB;
            direct = (((_e418 * _e419) * (1f + (((0.65f * dot(_e421, _e422)) * sqrt(_e425)) / 128f))) + ((_e432 * _e433) * (1f + (((0.65f * dot(_e435, _e436)) * sqrt(_e439)) / 128f))));
            let _e447 = p[3u];
            let _e449 = q[3u];
            let _e453 = direct;
            source = ((1f - (0.12f * max(_e447, _e449))) + (1.1f * _e453));
            let _e456 = transmission;
            let _e457 = nextT;
            let _e459 = source;
            let _e461 = scatter;
            scatter = (_e461 + ((_e456 - _e457) * _e459));
            let _e463 = (*lamp);
            let _e465 = pos;
            toLamp = (_e463.xyz - _e465);
            let _e467 = toLamp;
            let _e468 = toLamp;
            d2_ = dot(_e467, _e468);
            let _e471 = (*lamp)[3u];
            let _e472 = (_e471 > 0f);
            phi_672_ = _e472;
            if _e472 {
                let _e473 = d2_;
                let _e475 = (*lamp)[3u];
                let _e477 = (*lamp)[3u];
                phi_672_ = (_e473 < (_e475 * _e477));
            }
            let _e481 = phi_672_;
            if _e481 {
                let _e482 = pos;
                let _e483 = gridLo;
                let _e485 = gridScale;
                uv_1 = clamp((((_e482 - _e483) * _e485) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e489 = uv_1;
                cell = min(floor(_e489), vec3<f32>(6f, 6f, 1f));
                let _e492 = uv_1;
                let _e493 = cell;
                w = (_e492 - _e493);
                let _e496 = cell[0u];
                x = i32(_e496);
                let _e498 = x;
                if (_e498 < 4i) {
                    let _e500 = x;
                    let _e503 = (*maskA)[(_e500 & 3i)];
                    local = _e503;
                } else {
                    let _e504 = x;
                    let _e507 = (*maskB)[(_e504 & 3i)];
                    local = _e507;
                }
                let _e508 = local;
                a0_ = _e508;
                let _e509 = x;
                if (_e509 < 3i) {
                    let _e511 = x;
                    let _e515 = (*maskA)[((_e511 + 1i) & 3i)];
                    local_1 = _e515;
                } else {
                    let _e516 = x;
                    let _e520 = (*maskB)[((_e516 + 1i) & 3i)];
                    local_1 = _e520;
                }
                let _e521 = local_1;
                a1_ = _e521;
                let _e522 = a0_;
                let _e523 = a1_;
                let _e524 = a0_;
                let _e525 = a1_;
                let _e528 = cell[1u];
                let _e531 = cell[2u];
                packedBits = ((vec4<f32>(_e522, _e523, _e524, _e525) * exp2((-(_e528) - (8f * _e531)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e537 = packedBits;
                bits = floor(_e537);
                let _e539 = bits;
                shifted = floor((_e539 * 0.5f));
                let _e542 = bits;
                let _e543 = shifted;
                let _e546 = shifted;
                let _e547 = shifted;
                let _e553 = w[1u];
                vis = mix((_e542 - (_e543 * 2f)), (_e546 - (floor((_e547 * 0.5f)) * 2f)), vec4(_e553));
                let _e556 = vis;
                let _e558 = vis;
                let _e561 = w[0u];
                slices = mix(_e556.xz, _e558.yw, vec2(_e561));
                let _e565 = slices[0u];
                let _e567 = slices[1u];
                let _e569 = w[2u];
                visibility = mix(_e565, _e567, _e569);
                let _e571 = d2_;
                let _e573 = (*lamp)[3u];
                let _e575 = (*lamp)[3u];
                radial = (1f - (_e571 / (_e573 * _e575)));
                let _e579 = direction;
                let _e580 = toLamp;
                let _e582 = d2_;
                mu = (dot(_e579, _e580) / sqrt((_e582 + 64f)));
                let _e586 = mu;
                denom = (1.2025f - (0.9f * _e586));
                let _e589 = denom;
                let _e590 = denom;
                phase = (0.7975f / (_e589 * sqrt(_e590)));
                let _e594 = transmission;
                let _e595 = nextT;
                let _e597 = visibility;
                let _e599 = radial;
                let _e601 = radial;
                let _e603 = phase;
                let _e605 = shaft;
                shaft = (_e605 + (((((_e594 - _e595) * _e597) * _e599) * _e601) * _e603));
            }
            let _e607 = nextT;
            transmission = _e607;
            continue;
        } else {
            break;
        }
        continuing {
            let _e608 = i;
            i = (_e608 + 1i);
        }
    }
    let _e610 = transmission;
    let _e611 = scatter;
    let _e612 = shaft;
    return vec3<f32>(_e610, _e611, _e612);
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
    var frag_color2_: vec4<f32>;
    var param_12: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var sampledColor1_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor2_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_22: f32;
    var param_23: vec4<f32>;
    var phi_1238_: bool;

    let _e192 = unnamed.fogEyeT[3u];
    if (_e192 > 0f) {
        let _e194 = fog_tex_coord_1;
        let _e196 = unnamed.fogEyeT;
        let _e200 = unnamed.fogEyeT;
        param_2 = _e200.xyz;
        param_3 = (_e194 - _e196.xyz);
        let _e203 = unnamed.fogDistanceVector;
        param_4 = _e203;
        let _e205 = unnamed.fogDepthVector;
        param_5 = _e205;
        let _e208 = unnamed.fogEyeT[3u];
        param_6 = _e208;
        let _e210 = unnamed.fogLamp;
        param_7 = _e210;
        let _e212 = unnamed.fogMaskA;
        param_8 = _e212;
        let _e214 = unnamed.fogMaskB;
        param_9 = _e214;
        let _e215 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e215;
        let _e217 = transfer[0u];
        opacity = (1f - _e217);
        let _e220 = unnamed.fogColor;
        let _e223 = transfer[1u];
        let _e226 = unnamed.fogRgb;
        let _e229 = transfer[2u];
        let _e232 = opacity;
        let _e235 = (((_e220.xyz * _e223) + (_e226.xyz * _e229)) / vec3(max(_e232, 0.000001f)));
        let _e236 = opacity;
        let _e239 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e235.x, _e235.y, _e235.z, (_e236 * _e239));
    } else {
        let _e248 = unnamed.packed_indices[0i][3u];
        let _e254 = unnamed.packed_indices[0i][3u];
        let _e259 = fog_tex_coord_1;
        let _e261 = textureSample(wired_bindless_images[(_e248 & 4095u)], wired_bindless_samplers[((_e254 >> bitcast<u32>(12i)) & 255u)], _e259.xy);
        let _e263 = unnamed.fogColor;
        fog = (_e261 * _e263);
    }
    let _e265 = frag_color0In_1;
    param_10 = _e265.xyz;
    let _e267 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e269 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e267.x, _e267.y, _e267.z, _e269);
    let _e274 = frag_color1In_1;
    param_11 = _e274.xyz;
    let _e276 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e278 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e276.x, _e276.y, _e276.z, _e278);
    let _e283 = frag_color2In_1;
    param_12 = _e283.xyz;
    let _e285 = sRGBToLinear_u0028_vf3_u003b((&param_12));
    let _e287 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e285.x, _e285.y, _e285.z, _e287);
    param_13 = 0u;
    let _e292 = frag_tex_coord0_1;
    param_14 = _e292;
    param_15 = 0i;
    let _e293 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e293;
    param_16 = 1u;
    let _e294 = frag_tex_coord1_1;
    param_17 = _e294;
    param_18 = 1i;
    let _e295 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e295;
    param_19 = 2u;
    let _e296 = frag_tex_coord2_1;
    param_20 = _e296;
    param_21 = 2i;
    let _e297 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor2_ = _e297;
    let _e298 = sampledColor0_;
    let _e299 = frag_color0_;
    color0_ = (_e298 * _e299);
    if override_type_6_2 {
        let _e301 = sampledColor1_;
        let _e302 = frag_color1_;
        color1_ = (_e301 * _e302);
        let _e304 = sampledColor2_;
        let _e305 = frag_color2_;
        color2_ = (_e304 * _e305);
        let _e307 = color0_;
        let _e309 = color1_;
        let _e312 = color2_;
        let _e314 = ((_e307.xyz + _e309.xyz) + _e312.xyz);
        let _e316 = color0_[3u];
        let _e318 = color1_[3u];
        let _e321 = color2_[3u];
        base = vec4<f32>(_e314.x, _e314.y, _e314.z, ((_e316 * _e318) * _e321));
    } else {
        if override_type_6_3 {
            let _e327 = sampledColor1_;
            let _e328 = frag_color1_;
            color1_1 = (_e327 * _e328);
            let _e330 = sampledColor2_;
            let _e331 = frag_color2_;
            color2_1 = (_e330 * _e331);
            let _e334 = color0_[3u];
            let _e335 = color0_;
            color0_ = (_e335 * _e334);
            let _e338 = color1_1[3u];
            let _e339 = color1_1;
            color1_1 = (_e339 * _e338);
            let _e342 = color2_1[3u];
            let _e343 = color2_1;
            color2_1 = (_e343 * _e342);
            let _e345 = color0_;
            let _e347 = color1_1;
            let _e350 = color2_1;
            let _e352 = ((_e345.xyz + _e347.xyz) + _e350.xyz);
            let _e354 = color0_[3u];
            let _e356 = color1_1[3u];
            let _e359 = color2_1[3u];
            base = vec4<f32>(_e352.x, _e352.y, _e352.z, ((_e354 * _e356) * _e359));
        } else {
            if override_type_6_4 {
                let _e365 = sampledColor1_;
                let _e366 = frag_color1_;
                color1_2 = (_e365 * _e366);
                let _e368 = sampledColor2_;
                let _e369 = frag_color2_;
                color2_2 = (_e368 * _e369);
                let _e372 = color0_[3u];
                let _e374 = color0_;
                color0_ = (_e374 * (1f - _e372));
                let _e377 = color1_2[3u];
                let _e379 = color1_2;
                color1_2 = (_e379 * (1f - _e377));
                let _e382 = color2_2[3u];
                let _e384 = color2_2;
                color2_2 = (_e384 * (1f - _e382));
                let _e386 = color0_;
                let _e388 = color1_2;
                let _e391 = color2_2;
                let _e393 = ((_e386.xyz + _e388.xyz) + _e391.xyz);
                let _e395 = color0_[3u];
                let _e397 = color1_2[3u];
                let _e400 = color2_2[3u];
                base = vec4<f32>(_e393.x, _e393.y, _e393.z, ((_e395 * _e397) * _e400));
            } else {
                if override_type_6_5 {
                    let _e406 = sampledColor1_;
                    let _e407 = frag_color1_;
                    color1_3 = (_e406 * _e407);
                    let _e409 = sampledColor2_;
                    let _e410 = frag_color2_;
                    color2_3 = (_e409 * _e410);
                    let _e412 = color0_;
                    let _e413 = color1_3;
                    let _e415 = color1_3[3u];
                    let _e418 = color2_3;
                    let _e420 = color2_3[3u];
                    base = mix(mix(_e412, _e413, vec4(_e415)), _e418, vec4(_e420));
                } else {
                    if override_type_6_6 {
                        let _e423 = sampledColor1_;
                        let _e424 = frag_color1_;
                        color1_4 = (_e423 * _e424);
                        let _e426 = sampledColor2_;
                        let _e427 = frag_color2_;
                        color2_4 = (_e426 * _e427);
                        let _e429 = color2_4;
                        let _e430 = color1_4;
                        let _e431 = color0_;
                        let _e433 = color1_4[3u];
                        let _e437 = color2_4[3u];
                        base = mix(_e429, mix(_e430, _e431, vec4(_e433)), vec4(_e437));
                    } else {
                        if override_type_6_7 {
                            let _e440 = sampledColor1_;
                            let _e441 = frag_color1_;
                            color1_5 = (_e440 * _e441);
                            let _e443 = sampledColor2_;
                            let _e444 = frag_color2_;
                            color2_5 = (_e443 * _e444);
                            let _e446 = color2_5;
                            let _e448 = color2_5[3u];
                            let _e451 = color1_5;
                            let _e453 = color1_5[3u];
                            let _e457 = color0_;
                            base = (((_e446 + vec4(_e448)) * (_e451 + vec4(_e453))) * _e457);
                        } else {
                            let _e459 = sampledColor1_;
                            let _e460 = frag_color1_;
                            color1_6 = (_e459 * _e460);
                            let _e462 = sampledColor2_;
                            let _e463 = frag_color2_;
                            color2_6 = (_e462 * _e463);
                            let _e465 = color0_;
                            let _e467 = color1_6;
                            let _e470 = color2_6;
                            let _e472 = ((_e465.xyz * _e467.xyz) * _e470.xyz);
                            base[0u] = _e472.x;
                            base[1u] = _e472.y;
                            base[2u] = _e472.z;
                            let _e480 = color0_[3u];
                            let _e482 = color1_6[3u];
                            let _e485 = color2_6[3u];
                            base[3u] = ((_e480 * _e482) * _e485);
                        }
                    }
                }
            }
        }
    }
    phi_1238_ = override_type_6_8;
    if override_type_6_8 {
        let _e489 = unnamed.worldLightParams;
        phi_1238_ = any((_e489.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e494 = phi_1238_;
    if _e494 {
        let _e497 = unnamed.worldLightParams[1u];
        wetness = clamp(_e497, 0f, 1f);
        let _e501 = unnamed.worldLightParams[2u];
        frost = clamp(_e501, 0f, 1f);
        let _e503 = base;
        luminance = dot(_e503.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e506 = wetness;
        let _e508 = base;
        let _e510 = (_e508.xyz * mix(1f, 0.82f, _e506));
        base[0u] = _e510.x;
        base[1u] = _e510.y;
        base[2u] = _e510.z;
        let _e517 = base;
        let _e519 = luminance;
        let _e521 = luminance;
        let _e523 = luminance;
        let _e525 = frost;
        let _e528 = mix(_e517.xyz, vec3<f32>((_e519 * 0.88f), (_e521 * 0.94f), _e523), vec3((_e525 * 0.55f)));
        base[0u] = _e528.x;
        base[1u] = _e528.y;
        base[2u] = _e528.z;
    }
    let _e537 = unnamed.materialFactors[0u];
    if (_e537 >= 0f) {
        let _e540 = unnamed.materialBaseColor;
        let _e541 = base;
        base = (_e541 * _e540);
    }
    let _e543 = color0_;
    let _e546 = unnamed.emissionRadiance;
    let _e549 = base;
    let _e551 = (_e549.xyz + (_e543.xyz * _e546.xyz));
    base[0u] = _e551.x;
    base[1u] = _e551.y;
    base[2u] = _e551.z;
    let _e558 = wired_advanced_fog_enabled_u0028_();
    if _e558 {
        let _e559 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e559;
        if override_type_6_9 {
            let _e560 = fogAmount;
            let _e562 = base;
            let _e564 = (_e562.xyz * (1f - _e560));
            base[0u] = _e564.x;
            base[1u] = _e564.y;
            base[2u] = _e564.z;
        } else {
            if override_type_6_10 {
                let _e571 = fogAmount;
                let _e573 = base;
                base = (_e573 * (1f - _e571));
            } else {
                if override_type_6_11 {
                    let _e575 = fogAmount;
                    let _e578 = base[3u];
                    base[3u] = (_e578 * (1f - _e575));
                } else {
                    let _e581 = base;
                    let _e584 = unnamed.advancedFogColorDensity;
                    let _e586 = fogAmount;
                    let _e588 = mix(_e581.xyz, _e584.xyz, vec3(_e586));
                    base[0u] = _e588.x;
                    base[1u] = _e588.y;
                    base[2u] = _e588.z;
                }
            }
        }
    } else {
        if override_type_6_12 {
            let _e595 = base;
            let _e598 = fog[3u];
            let _e600 = (_e595.xyz * (1f - _e598));
            base[0u] = _e600.x;
            base[1u] = _e600.y;
            base[2u] = _e600.z;
        } else {
            if override_type_6_13 {
                let _e607 = base;
                let _e609 = fog[3u];
                base = (_e607 * (1f - _e609));
            } else {
                if override_type_6_14 {
                    let _e613 = base[3u];
                    let _e615 = fog[3u];
                    base[3u] = (_e613 * (1f - _e615));
                } else {
                    let _e619 = base;
                    let _e620 = fog;
                    let _e622 = fog[3u];
                    base = mix(_e619, _e620, vec4(_e622));
                }
            }
        }
    }
    if override_type_6_15 {
        let _e626 = base[3u];
        if (_e626 == 0f) {
            discard;
        }
    } else {
        if override_type_6_16 {
            let _e628 = base;
            let _e630 = base;
            if (dot(_e628.xyz, _e630.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e634 = base;
    out_color = _e634;
    param_22 = 1f;
    let _e635 = base;
    param_23 = _e635;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_22), (&param_23));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e25 = out_temporal_velocity;
    let _e26 = out_temporal_validity;
    let _e27 = out_color;
    return FragmentOutput(_e25, _e26, _e27);
}
