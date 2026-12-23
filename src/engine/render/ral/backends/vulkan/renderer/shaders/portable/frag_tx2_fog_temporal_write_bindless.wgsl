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

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
var<private> temporalOutcome_1: u32;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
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

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_90_: bool;

    let _e136 = (*value);
    let _e137 = (*value);
    let _e139 = all((_e136 == _e137));
    phi_90_ = _e139;
    if _e139 {
        let _e140 = (*value);
        phi_90_ = all((abs(_e140) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e145 = phi_90_;
    return _e145;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_75_: bool;

    let _e136 = (*value_1);
    let _e137 = (*value_1);
    let _e139 = all((_e136 == _e137));
    phi_75_ = _e139;
    if _e139 {
        let _e140 = (*value_1);
        phi_75_ = all((abs(_e140) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e145 = phi_75_;
    return _e145;
}

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    var param: vec4<f32>;
    var param_1: vec4<f32>;
    var currentNdc: vec2<f32>;
    var previousNdc: vec2<f32>;
    var param_2: vec2<f32>;
    var param_3: vec2<f32>;
    var currentUv: vec2<f32>;
    var previousUv: vec2<f32>;
    var velocity: vec2<f32>;
    var param_4: vec2<f32>;
    var phi_114_: bool;
    var phi_123_: bool;
    var phi_133_: bool;
    var phi_140_: bool;
    var phi_169_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e147 = temporalOutcome_1;
    let _e148 = (_e147 != 1u);
    phi_114_ = _e148;
    if !(_e148) {
        let _e150 = temporalCurrentClip_1;
        param = _e150;
        let _e151 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_114_ = !(_e151);
    }
    let _e154 = phi_114_;
    phi_123_ = _e154;
    if !(_e154) {
        let _e156 = temporalPreviousClip_1;
        param_1 = _e156;
        let _e157 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_123_ = !(_e157);
    }
    let _e160 = phi_123_;
    phi_133_ = _e160;
    if !(_e160) {
        let _e163 = temporalCurrentClip_1[3u];
        phi_133_ = (_e163 <= 0.000001f);
    }
    let _e166 = phi_133_;
    phi_140_ = _e166;
    if !(_e166) {
        let _e169 = temporalPreviousClip_1[3u];
        phi_140_ = (_e169 <= 0.000001f);
    }
    let _e172 = phi_140_;
    if _e172 {
        return;
    }
    let _e173 = temporalCurrentClip_1;
    let _e176 = temporalCurrentClip_1[3u];
    currentNdc = (_e173.xy / vec2(_e176));
    let _e179 = temporalPreviousClip_1;
    let _e182 = temporalPreviousClip_1[3u];
    previousNdc = (_e179.xy / vec2(_e182));
    let _e185 = currentNdc;
    param_2 = _e185;
    let _e186 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e187 = !(_e186);
    phi_169_ = _e187;
    if !(_e187) {
        let _e189 = previousNdc;
        param_3 = _e189;
        let _e190 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_169_ = !(_e190);
    }
    let _e193 = phi_169_;
    if _e193 {
        return;
    }
    let _e194 = currentNdc;
    currentUv = ((_e194 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e197 = previousNdc;
    previousUv = ((_e197 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e200 = currentUv;
    let _e201 = previousUv;
    velocity = (_e200 - _e201);
    let _e203 = velocity;
    param_4 = _e203;
    let _e204 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e204) {
        return;
    }
    let _e206 = velocity;
    out_temporal_velocity = _e206;
    let _e207 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e207, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e138 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e138 + 0.5f));
    let _e143 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e145 = fogType;
    let _e148 = fogType;
    return (((_e143 > 0.5f) && (_e145 >= 1i)) && (_e148 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e138 = wired_advanced_fog_enabled_u0028_();
    if !(_e138) {
        return 0f;
    }
    let _e141 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e141, 0.000001f));
    let _e146 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e146 + 0.5f));
    let _e149 = fogType_1;
    if (_e149 == 1i) {
        let _e153 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e153 <= 0f) {
            return 0f;
        }
        let _e155 = viewDepth;
        let _e158 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e155 / _e158), 0f, 1f);
    }
    let _e163 = unnamed.advancedFogColorDensity[3u];
    let _e165 = viewDepth;
    opticalDepth = (max(_e163, 0f) * _e165);
    let _e167 = fogType_1;
    if (_e167 == 2i) {
        let _e169 = opticalDepth;
        return clamp((1f - exp(-(_e169))), 0f, 1f);
    }
    let _e174 = opticalDepth;
    let _e175 = opticalDepth;
    return clamp((1f - exp(-((_e174 * _e175)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e138 = (*rgb);
    let _e141 = unnamed.worldLightParams[0u];
    boosted = (_e138 * _e141);
    let _e144 = boosted[0u];
    let _e146 = boosted[1u];
    let _e148 = boosted[2u];
    peak = max(_e144, max(_e146, _e148));
    let _e151 = peak;
    if (_e151 > 1f) {
        let _e153 = peak;
        let _e154 = boosted;
        boosted = (_e154 / vec3(_e153));
    }
    let _e157 = boosted;
    return _e157;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e139 = (*c);
    (*c) = max(_e139, vec3<f32>(0f, 0f, 0f));
    let _e141 = (*c);
    cutoff = (_e141 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e143 = (*c);
    lo = (_e143 / vec3(12.92f));
    let _e146 = (*c);
    hi = pow(((_e146 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e151 = hi;
    let _e152 = lo;
    let _e153 = cutoff;
    return mix(_e151, _e152, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e153));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e141 = (*role);
    let _e143 = (*role);
    let _e148 = unnamed.packed_indices[(_e141 / 4u)][(_e143 % 4u)];
    let _e151 = (*role);
    let _e153 = (*role);
    let _e158 = unnamed.packed_indices[(_e151 / 4u)][(_e153 % 4u)];
    let _e163 = (*uv);
    let _e164 = textureSample(wired_bindless_images[(_e148 & 4095u)], wired_bindless_samplers[((_e158 >> bitcast<u32>(12i)) & 255u)], _e163);
    c_1 = _e164;
    let _e165 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e165))) == 0i) {
        let _e170 = c_1;
        param_5 = _e170.xyz;
        let _e172 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e172.x;
        c_1[1u] = _e172.y;
        c_1[2u] = _e172.z;
    }
    let _e179 = (*slot);
    if (lightmap_slot == (_e179 + 1i)) {
        let _e182 = c_1;
        param_6 = _e182.xyz;
        let _e184 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e184.x;
        c_1[1u] = _e184.y;
        c_1[2u] = _e184.z;
    }
    let _e191 = c_1;
    return _e191;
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
    var phi_790_: bool;

    let _e203 = (*lower);
    lo_1 = _e203.xyz;
    let _e205 = (*upper);
    hi_1 = _e205.xyz;
    let _e207 = (*ray);
    let _e210 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e207)) / max(abs(_e210), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e214 = lo_1;
    let _e215 = (*eye);
    let _e217 = inv;
    a = ((_e214 - _e215) * _e217);
    let _e219 = hi_1;
    let _e220 = (*eye);
    let _e222 = inv;
    b = ((_e219 - _e220) * _e222);
    let _e224 = a;
    let _e225 = b;
    nearT = min(_e224, _e225);
    let _e227 = a;
    let _e228 = b;
    farT = max(_e227, _e228);
    let _e231 = nearT[0u];
    let _e233 = nearT[1u];
    let _e235 = nearT[2u];
    enter = max(0f, max(_e231, max(_e233, _e235)));
    let _e240 = farT[0u];
    let _e242 = farT[1u];
    let _e244 = farT[2u];
    leave = min(1f, min(_e240, min(_e242, _e244)));
    let _e248 = leave;
    let _e249 = enter;
    if (_e248 <= _e249) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e252 = (*lower)[3u];
    let _e254 = scale;
    p = floor((vec4(_e252) / _e254));
    let _e258 = (*upper)[3u];
    let _e260 = scale;
    q = floor((vec4(_e258) / _e260));
    let _e263 = p;
    let _e264 = p;
    p = ((_e263 - (floor((_e264 / vec4(64f))) * 64f)) / vec4(63f));
    let _e272 = q;
    let _e273 = q;
    q = ((_e272 - (floor((_e273 / vec4(64f))) * 64f)) / vec4(63f));
    let _e281 = hi_1;
    let _e282 = lo_1;
    extent = ((_e281 - _e282) + vec3<f32>(0f, 0f, 128f));
    let _e285 = lo_1;
    let _e286 = p;
    let _e288 = extent;
    lightA = (_e285 + (_e286.xyz * _e288));
    let _e291 = lo_1;
    let _e292 = q;
    let _e294 = extent;
    lightB = (_e291 + (_e292.xyz * _e294));
    let _e298 = hi_1[2u];
    let _e300 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e298 - _e300) * 0.4f)));
    let _e305 = (*ray);
    distanceToSurface = max(length(_e305), 0.0001f);
    let _e308 = (*ray);
    let _e309 = distanceToSurface;
    direction = (_e308 / vec3(_e309));
    let _e312 = leave;
    let _e313 = enter;
    strideT = ((_e312 - _e313) * 0.25f);
    let _e316 = distanceToSurface;
    let _e317 = strideT;
    let _e319 = (*extinction);
    stepStops = ((_e316 * _e317) * _e319);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e321 = lo_1;
    let _e322 = (*lamp);
    let _e325 = (*lamp)[3u];
    gridLo = max(_e321, (_e322.xyz - vec3(_e325)));
    let _e329 = hi_1;
    let _e330 = (*lamp);
    let _e333 = (*lamp)[3u];
    gridHi = min(_e329, (_e330.xyz + vec3(_e333)));
    let _e337 = gridHi;
    let _e338 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e337 - _e338), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e342 = i;
        if (_e342 < 4i) {
            let _e344 = (*eye);
            let _e345 = (*ray);
            let _e346 = enter;
            let _e347 = i;
            let _e350 = strideT;
            pos = (_e344 + (_e345 * (_e346 + ((f32(_e347) + 0.5f) * _e350))));
            let _e356 = hi_1[2u];
            let _e358 = pos[2u];
            height = max((_e356 - _e358), 0f);
            let _e361 = pos;
            fold = sin(dot(_e361, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e364 = fold;
            let _e365 = pos;
            let _e367 = fold;
            strata = (_e364 * sin((dot(_e365, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e367)));
            let _e371 = height;
            let _e372 = strata;
            layer = max(0f, (_e371 * (1f + (0.32f * _e372))));
            let _e377 = edge;
            let _e378 = layer;
            let _e380 = height;
            let _e386 = strata;
            density = ((smoothstep(0f, _e377, _e378) * (0.78f + (0.42f * min((_e380 / 64f), 1f)))) * (1f + (0.22f * _e386)));
            let _e390 = transmission;
            let _e391 = stepStops;
            let _e393 = density;
            nextT = (_e390 * exp2((-(_e391) * _e393)));
            let _e397 = lightA;
            let _e398 = pos;
            da = (_e397 - _e398);
            let _e400 = lightB;
            let _e401 = pos;
            db = (_e400 - _e401);
            let _e403 = da;
            let _e404 = da;
            fallA = (16384f / (16384f + dot(_e403, _e404)));
            let _e408 = db;
            let _e409 = db;
            fallB = (16384f / (16384f + dot(_e408, _e409)));
            let _e414 = p[3u];
            let _e415 = fallA;
            let _e417 = direction;
            let _e418 = da;
            let _e421 = fallA;
            let _e428 = q[3u];
            let _e429 = fallB;
            let _e431 = direction;
            let _e432 = db;
            let _e435 = fallB;
            direct = (((_e414 * _e415) * (1f + (((0.65f * dot(_e417, _e418)) * sqrt(_e421)) / 128f))) + ((_e428 * _e429) * (1f + (((0.65f * dot(_e431, _e432)) * sqrt(_e435)) / 128f))));
            let _e443 = p[3u];
            let _e445 = q[3u];
            let _e449 = direct;
            source = ((1f - (0.12f * max(_e443, _e445))) + (1.1f * _e449));
            let _e452 = transmission;
            let _e453 = nextT;
            let _e455 = source;
            let _e457 = scatter;
            scatter = (_e457 + ((_e452 - _e453) * _e455));
            let _e459 = (*lamp);
            let _e461 = pos;
            toLamp = (_e459.xyz - _e461);
            let _e463 = toLamp;
            let _e464 = toLamp;
            d2_ = dot(_e463, _e464);
            let _e467 = (*lamp)[3u];
            let _e468 = (_e467 > 0f);
            phi_790_ = _e468;
            if _e468 {
                let _e469 = d2_;
                let _e471 = (*lamp)[3u];
                let _e473 = (*lamp)[3u];
                phi_790_ = (_e469 < (_e471 * _e473));
            }
            let _e477 = phi_790_;
            if _e477 {
                let _e478 = pos;
                let _e479 = gridLo;
                let _e481 = gridScale;
                uv_1 = clamp((((_e478 - _e479) * _e481) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e485 = uv_1;
                cell = min(floor(_e485), vec3<f32>(6f, 6f, 1f));
                let _e488 = uv_1;
                let _e489 = cell;
                w = (_e488 - _e489);
                let _e492 = cell[0u];
                x = i32(_e492);
                let _e494 = x;
                if (_e494 < 4i) {
                    let _e496 = x;
                    let _e499 = (*maskA)[(_e496 & 3i)];
                    local = _e499;
                } else {
                    let _e500 = x;
                    let _e503 = (*maskB)[(_e500 & 3i)];
                    local = _e503;
                }
                let _e504 = local;
                a0_ = _e504;
                let _e505 = x;
                if (_e505 < 3i) {
                    let _e507 = x;
                    let _e511 = (*maskA)[((_e507 + 1i) & 3i)];
                    local_1 = _e511;
                } else {
                    let _e512 = x;
                    let _e516 = (*maskB)[((_e512 + 1i) & 3i)];
                    local_1 = _e516;
                }
                let _e517 = local_1;
                a1_ = _e517;
                let _e518 = a0_;
                let _e519 = a1_;
                let _e520 = a0_;
                let _e521 = a1_;
                let _e524 = cell[1u];
                let _e527 = cell[2u];
                packedBits = ((vec4<f32>(_e518, _e519, _e520, _e521) * exp2((-(_e524) - (8f * _e527)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e533 = packedBits;
                bits = floor(_e533);
                let _e535 = bits;
                shifted = floor((_e535 * 0.5f));
                let _e538 = bits;
                let _e539 = shifted;
                let _e542 = shifted;
                let _e543 = shifted;
                let _e549 = w[1u];
                vis = mix((_e538 - (_e539 * 2f)), (_e542 - (floor((_e543 * 0.5f)) * 2f)), vec4(_e549));
                let _e552 = vis;
                let _e554 = vis;
                let _e557 = w[0u];
                slices = mix(_e552.xz, _e554.yw, vec2(_e557));
                let _e561 = slices[0u];
                let _e563 = slices[1u];
                let _e565 = w[2u];
                visibility = mix(_e561, _e563, _e565);
                let _e567 = d2_;
                let _e569 = (*lamp)[3u];
                let _e571 = (*lamp)[3u];
                radial = (1f - (_e567 / (_e569 * _e571)));
                let _e575 = direction;
                let _e576 = toLamp;
                let _e578 = d2_;
                mu = (dot(_e575, _e576) / sqrt((_e578 + 64f)));
                let _e582 = mu;
                denom = (1.2025f - (0.9f * _e582));
                let _e585 = denom;
                let _e586 = denom;
                phase = (0.7975f / (_e585 * sqrt(_e586)));
                let _e590 = transmission;
                let _e591 = nextT;
                let _e593 = visibility;
                let _e595 = radial;
                let _e597 = radial;
                let _e599 = phase;
                let _e601 = shaft;
                shaft = (_e601 + (((((_e590 - _e591) * _e593) * _e595) * _e597) * _e599));
            }
            let _e603 = nextT;
            transmission = _e603;
            continue;
        } else {
            break;
        }
        continuing {
            let _e604 = i;
            i = (_e604 + 1i);
        }
    }
    let _e606 = transmission;
    let _e607 = scatter;
    let _e608 = shaft;
    return vec3<f32>(_e606, _e607, _e608);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;
    var param_9: vec4<f32>;
    var param_10: vec4<f32>;
    var param_11: f32;
    var param_12: vec4<f32>;
    var param_13: vec4<f32>;
    var param_14: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_15: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor1_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var sampledColor2_: vec4<f32>;
    var param_22: u32;
    var param_23: vec2<f32>;
    var param_24: i32;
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
    var param_25: f32;
    var param_26: vec4<f32>;
    var phi_1192_: bool;

    let _e176 = unnamed.fogEyeT[3u];
    if (_e176 > 0f) {
        let _e178 = fog_tex_coord_1;
        let _e180 = unnamed.fogEyeT;
        let _e184 = unnamed.fogEyeT;
        param_7 = _e184.xyz;
        param_8 = (_e178 - _e180.xyz);
        let _e187 = unnamed.fogDistanceVector;
        param_9 = _e187;
        let _e189 = unnamed.fogDepthVector;
        param_10 = _e189;
        let _e192 = unnamed.fogEyeT[3u];
        param_11 = _e192;
        let _e194 = unnamed.fogLamp;
        param_12 = _e194;
        let _e196 = unnamed.fogMaskA;
        param_13 = _e196;
        let _e198 = unnamed.fogMaskB;
        param_14 = _e198;
        let _e199 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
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
    param_15 = _e249.xyz;
    let _e251 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e253 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e251.x, _e251.y, _e251.z, _e253);
    param_16 = 0u;
    let _e258 = frag_tex_coord0_1;
    param_17 = _e258;
    param_18 = 0i;
    let _e259 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e259;
    param_19 = 1u;
    let _e260 = frag_tex_coord1_1;
    param_20 = _e260;
    param_21 = 1i;
    let _e261 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor1_ = _e261;
    param_22 = 2u;
    let _e262 = frag_tex_coord2_1;
    param_23 = _e262;
    param_24 = 2i;
    let _e263 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_22), (&param_23), (&param_24));
    sampledColor2_ = _e263;
    let _e264 = sampledColor0_;
    let _e265 = frag_color0_;
    color0_ = (_e264 * _e265);
    if override_type_3_ {
        let _e267 = sampledColor1_;
        color1_ = _e267;
        let _e268 = sampledColor2_;
        color2_ = _e268;
        let _e269 = color0_;
        let _e271 = color1_;
        let _e274 = color2_;
        let _e276 = ((_e269.xyz + _e271.xyz) + _e274.xyz);
        let _e278 = color0_[3u];
        let _e280 = color1_[3u];
        let _e283 = color2_[3u];
        base = vec4<f32>(_e276.x, _e276.y, _e276.z, ((_e278 * _e280) * _e283));
    } else {
        if override_type_3_1 {
            let _e289 = sampledColor1_;
            let _e290 = frag_color0_;
            color1_1 = (_e289 * _e290);
            let _e292 = sampledColor2_;
            let _e293 = frag_color0_;
            color2_1 = (_e292 * _e293);
            let _e295 = color0_;
            let _e297 = color1_1;
            let _e300 = color2_1;
            let _e302 = ((_e295.xyz + _e297.xyz) + _e300.xyz);
            let _e304 = color0_[3u];
            let _e306 = color1_1[3u];
            let _e309 = color2_1[3u];
            base = vec4<f32>(_e302.x, _e302.y, _e302.z, ((_e304 * _e306) * _e309));
        } else {
            let _e315 = sampledColor1_;
            color1_2 = _e315;
            let _e316 = sampledColor2_;
            color2_2 = _e316;
            let _e317 = color0_;
            let _e319 = color1_2;
            let _e322 = color2_2;
            let _e324 = ((_e317.xyz * _e319.xyz) * _e322.xyz);
            base[0u] = _e324.x;
            base[1u] = _e324.y;
            base[2u] = _e324.z;
            let _e332 = color0_[3u];
            let _e334 = color1_2[3u];
            let _e337 = color2_2[3u];
            base[3u] = ((_e332 * _e334) * _e337);
        }
    }
    phi_1192_ = override_type_3_2;
    if override_type_3_2 {
        let _e341 = unnamed.worldLightParams;
        phi_1192_ = any((_e341.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e346 = phi_1192_;
    if _e346 {
        let _e349 = unnamed.worldLightParams[1u];
        wetness = clamp(_e349, 0f, 1f);
        let _e353 = unnamed.worldLightParams[2u];
        frost = clamp(_e353, 0f, 1f);
        let _e355 = base;
        luminance = dot(_e355.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e358 = wetness;
        let _e360 = base;
        let _e362 = (_e360.xyz * mix(1f, 0.82f, _e358));
        base[0u] = _e362.x;
        base[1u] = _e362.y;
        base[2u] = _e362.z;
        let _e369 = base;
        let _e371 = luminance;
        let _e373 = luminance;
        let _e375 = luminance;
        let _e377 = frost;
        let _e380 = mix(_e369.xyz, vec3<f32>((_e371 * 0.88f), (_e373 * 0.94f), _e375), vec3((_e377 * 0.55f)));
        base[0u] = _e380.x;
        base[1u] = _e380.y;
        base[2u] = _e380.z;
    }
    let _e389 = unnamed.materialFactors[0u];
    if (_e389 >= 0f) {
        let _e392 = unnamed.materialBaseColor;
        let _e393 = base;
        base = (_e393 * _e392);
    }
    let _e395 = color0_;
    let _e398 = unnamed.emissionRadiance;
    let _e401 = base;
    let _e403 = (_e401.xyz + (_e395.xyz * _e398.xyz));
    base[0u] = _e403.x;
    base[1u] = _e403.y;
    base[2u] = _e403.z;
    let _e410 = wired_advanced_fog_enabled_u0028_();
    if _e410 {
        let _e411 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e411;
        if override_type_3_3 {
            let _e412 = fogAmount;
            let _e414 = base;
            let _e416 = (_e414.xyz * (1f - _e412));
            base[0u] = _e416.x;
            base[1u] = _e416.y;
            base[2u] = _e416.z;
        } else {
            if override_type_3_4 {
                let _e423 = fogAmount;
                let _e425 = base;
                base = (_e425 * (1f - _e423));
            } else {
                if override_type_3_5 {
                    let _e427 = fogAmount;
                    let _e430 = base[3u];
                    base[3u] = (_e430 * (1f - _e427));
                } else {
                    let _e433 = base;
                    let _e436 = unnamed.advancedFogColorDensity;
                    let _e438 = fogAmount;
                    let _e440 = mix(_e433.xyz, _e436.xyz, vec3(_e438));
                    base[0u] = _e440.x;
                    base[1u] = _e440.y;
                    base[2u] = _e440.z;
                }
            }
        }
    } else {
        if override_type_3_6 {
            let _e447 = base;
            let _e450 = fog[3u];
            let _e452 = (_e447.xyz * (1f - _e450));
            base[0u] = _e452.x;
            base[1u] = _e452.y;
            base[2u] = _e452.z;
        } else {
            if override_type_3_7 {
                let _e459 = base;
                let _e461 = fog[3u];
                base = (_e459 * (1f - _e461));
            } else {
                if override_type_3_8 {
                    let _e465 = base[3u];
                    let _e467 = fog[3u];
                    base[3u] = (_e465 * (1f - _e467));
                } else {
                    let _e471 = base;
                    let _e472 = fog;
                    let _e474 = fog[3u];
                    base = mix(_e471, _e472, vec4(_e474));
                }
            }
        }
    }
    if override_type_3_9 {
        let _e478 = base[3u];
        if (_e478 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e480 = base;
            let _e482 = base;
            if (dot(_e480.xyz, _e482.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e486 = base;
    out_color = _e486;
    param_25 = 1f;
    let _e487 = base;
    param_26 = _e487;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_25), (&param_26));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
