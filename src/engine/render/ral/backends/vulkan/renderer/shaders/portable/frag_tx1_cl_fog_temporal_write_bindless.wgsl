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
override override_type_3_2: bool = (override_type_3_ || override_type_3_1);
override override_type_3_3: bool = (tex_mode == 3i);
override override_type_3_4: bool = (tex_mode == 4i);
override override_type_3_5: bool = (tex_mode == 5i);
override override_type_3_6: bool = (tex_mode == 6i);
override override_type_3_7: bool = (tex_mode == 7i);
override override_type_3_8: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_15: bool = (discard_mode == 1i);
override override_type_3_16: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_90_: bool;

    let _e142 = (*value);
    let _e143 = (*value);
    let _e145 = all((_e142 == _e143));
    phi_90_ = _e145;
    if _e145 {
        let _e146 = (*value);
        phi_90_ = all((abs(_e146) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e151 = phi_90_;
    return _e151;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_75_: bool;

    let _e142 = (*value_1);
    let _e143 = (*value_1);
    let _e145 = all((_e142 == _e143));
    phi_75_ = _e145;
    if _e145 {
        let _e146 = (*value_1);
        phi_75_ = all((abs(_e146) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e151 = phi_75_;
    return _e151;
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
    let _e153 = temporalOutcome_1;
    let _e154 = (_e153 != 1u);
    phi_114_ = _e154;
    if !(_e154) {
        let _e156 = temporalCurrentClip_1;
        param = _e156;
        let _e157 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_114_ = !(_e157);
    }
    let _e160 = phi_114_;
    phi_123_ = _e160;
    if !(_e160) {
        let _e162 = temporalPreviousClip_1;
        param_1 = _e162;
        let _e163 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_123_ = !(_e163);
    }
    let _e166 = phi_123_;
    phi_133_ = _e166;
    if !(_e166) {
        let _e169 = temporalCurrentClip_1[3u];
        phi_133_ = (_e169 <= 0.000001f);
    }
    let _e172 = phi_133_;
    phi_140_ = _e172;
    if !(_e172) {
        let _e175 = temporalPreviousClip_1[3u];
        phi_140_ = (_e175 <= 0.000001f);
    }
    let _e178 = phi_140_;
    if _e178 {
        return;
    }
    let _e179 = temporalCurrentClip_1;
    let _e182 = temporalCurrentClip_1[3u];
    currentNdc = (_e179.xy / vec2(_e182));
    let _e185 = temporalPreviousClip_1;
    let _e188 = temporalPreviousClip_1[3u];
    previousNdc = (_e185.xy / vec2(_e188));
    let _e191 = currentNdc;
    param_2 = _e191;
    let _e192 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e193 = !(_e192);
    phi_169_ = _e193;
    if !(_e193) {
        let _e195 = previousNdc;
        param_3 = _e195;
        let _e196 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_169_ = !(_e196);
    }
    let _e199 = phi_169_;
    if _e199 {
        return;
    }
    let _e200 = currentNdc;
    currentUv = ((_e200 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e203 = previousNdc;
    previousUv = ((_e203 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e206 = currentUv;
    let _e207 = previousUv;
    velocity = (_e206 - _e207);
    let _e209 = velocity;
    param_4 = _e209;
    let _e210 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e210) {
        return;
    }
    let _e212 = velocity;
    out_temporal_velocity = _e212;
    let _e213 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e213, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e144 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e144 + 0.5f));
    let _e149 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e151 = fogType;
    let _e154 = fogType;
    return (((_e149 > 0.5f) && (_e151 >= 1i)) && (_e154 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e144 = wired_advanced_fog_enabled_u0028_();
    if !(_e144) {
        return 0f;
    }
    let _e147 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e147, 0.000001f));
    let _e152 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e152 + 0.5f));
    let _e155 = fogType_1;
    if (_e155 == 1i) {
        let _e159 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e159 <= 0f) {
            return 0f;
        }
        let _e161 = viewDepth;
        let _e164 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e161 / _e164), 0f, 1f);
    }
    let _e169 = unnamed.advancedFogColorDensity[3u];
    let _e171 = viewDepth;
    opticalDepth = (max(_e169, 0f) * _e171);
    let _e173 = fogType_1;
    if (_e173 == 2i) {
        let _e175 = opticalDepth;
        return clamp((1f - exp(-(_e175))), 0f, 1f);
    }
    let _e180 = opticalDepth;
    let _e181 = opticalDepth;
    return clamp((1f - exp(-((_e180 * _e181)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e144 = (*rgb);
    let _e147 = unnamed.worldLightParams[0u];
    boosted = (_e144 * _e147);
    let _e150 = boosted[0u];
    let _e152 = boosted[1u];
    let _e154 = boosted[2u];
    peak = max(_e150, max(_e152, _e154));
    let _e157 = peak;
    if (_e157 > 1f) {
        let _e159 = peak;
        let _e160 = boosted;
        boosted = (_e160 / vec3(_e159));
    }
    let _e163 = boosted;
    return _e163;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e145 = (*c);
    (*c) = max(_e145, vec3<f32>(0f, 0f, 0f));
    let _e147 = (*c);
    cutoff = (_e147 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e149 = (*c);
    lo = (_e149 / vec3(12.92f));
    let _e152 = (*c);
    hi = pow(((_e152 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e157 = hi;
    let _e158 = lo;
    let _e159 = cutoff;
    return mix(_e157, _e158, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e159));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e147 = (*role);
    let _e149 = (*role);
    let _e154 = unnamed.packed_indices[(_e147 / 4u)][(_e149 % 4u)];
    let _e157 = (*role);
    let _e159 = (*role);
    let _e164 = unnamed.packed_indices[(_e157 / 4u)][(_e159 % 4u)];
    let _e169 = (*uv);
    let _e170 = textureSample(wired_bindless_images[(_e154 & 4095u)], wired_bindless_samplers[((_e164 >> bitcast<u32>(12i)) & 255u)], _e169);
    c_1 = _e170;
    let _e171 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e171))) == 0i) {
        let _e176 = c_1;
        param_5 = _e176.xyz;
        let _e178 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e178.x;
        c_1[1u] = _e178.y;
        c_1[2u] = _e178.z;
    }
    let _e185 = (*slot);
    if (lightmap_slot == (_e185 + 1i)) {
        let _e188 = c_1;
        param_6 = _e188.xyz;
        let _e190 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e190.x;
        c_1[1u] = _e190.y;
        c_1[2u] = _e190.z;
    }
    let _e197 = c_1;
    return _e197;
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

    let _e209 = (*lower);
    lo_1 = _e209.xyz;
    let _e211 = (*upper);
    hi_1 = _e211.xyz;
    let _e213 = (*ray);
    let _e216 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e213)) / max(abs(_e216), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e220 = lo_1;
    let _e221 = (*eye);
    let _e223 = inv;
    a = ((_e220 - _e221) * _e223);
    let _e225 = hi_1;
    let _e226 = (*eye);
    let _e228 = inv;
    b = ((_e225 - _e226) * _e228);
    let _e230 = a;
    let _e231 = b;
    nearT = min(_e230, _e231);
    let _e233 = a;
    let _e234 = b;
    farT = max(_e233, _e234);
    let _e237 = nearT[0u];
    let _e239 = nearT[1u];
    let _e241 = nearT[2u];
    enter = max(0f, max(_e237, max(_e239, _e241)));
    let _e246 = farT[0u];
    let _e248 = farT[1u];
    let _e250 = farT[2u];
    leave = min(1f, min(_e246, min(_e248, _e250)));
    let _e254 = leave;
    let _e255 = enter;
    if (_e254 <= _e255) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e258 = (*lower)[3u];
    let _e260 = scale;
    p = floor((vec4(_e258) / _e260));
    let _e264 = (*upper)[3u];
    let _e266 = scale;
    q = floor((vec4(_e264) / _e266));
    let _e269 = p;
    let _e270 = p;
    p = ((_e269 - (floor((_e270 / vec4(64f))) * 64f)) / vec4(63f));
    let _e278 = q;
    let _e279 = q;
    q = ((_e278 - (floor((_e279 / vec4(64f))) * 64f)) / vec4(63f));
    let _e287 = hi_1;
    let _e288 = lo_1;
    extent = ((_e287 - _e288) + vec3<f32>(0f, 0f, 128f));
    let _e291 = lo_1;
    let _e292 = p;
    let _e294 = extent;
    lightA = (_e291 + (_e292.xyz * _e294));
    let _e297 = lo_1;
    let _e298 = q;
    let _e300 = extent;
    lightB = (_e297 + (_e298.xyz * _e300));
    let _e304 = hi_1[2u];
    let _e306 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e304 - _e306) * 0.4f)));
    let _e311 = (*ray);
    distanceToSurface = max(length(_e311), 0.0001f);
    let _e314 = (*ray);
    let _e315 = distanceToSurface;
    direction = (_e314 / vec3(_e315));
    let _e318 = leave;
    let _e319 = enter;
    strideT = ((_e318 - _e319) * 0.25f);
    let _e322 = distanceToSurface;
    let _e323 = strideT;
    let _e325 = (*extinction);
    stepStops = ((_e322 * _e323) * _e325);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e327 = lo_1;
    let _e328 = (*lamp);
    let _e331 = (*lamp)[3u];
    gridLo = max(_e327, (_e328.xyz - vec3(_e331)));
    let _e335 = hi_1;
    let _e336 = (*lamp);
    let _e339 = (*lamp)[3u];
    gridHi = min(_e335, (_e336.xyz + vec3(_e339)));
    let _e343 = gridHi;
    let _e344 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e343 - _e344), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e348 = i;
        if (_e348 < 4i) {
            let _e350 = (*eye);
            let _e351 = (*ray);
            let _e352 = enter;
            let _e353 = i;
            let _e356 = strideT;
            pos = (_e350 + (_e351 * (_e352 + ((f32(_e353) + 0.5f) * _e356))));
            let _e362 = hi_1[2u];
            let _e364 = pos[2u];
            height = max((_e362 - _e364), 0f);
            let _e367 = pos;
            fold = sin(dot(_e367, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e370 = fold;
            let _e371 = pos;
            let _e373 = fold;
            strata = (_e370 * sin((dot(_e371, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e373)));
            let _e377 = height;
            let _e378 = strata;
            layer = max(0f, (_e377 * (1f + (0.32f * _e378))));
            let _e383 = edge;
            let _e384 = layer;
            let _e386 = height;
            let _e392 = strata;
            density = ((smoothstep(0f, _e383, _e384) * (0.78f + (0.42f * min((_e386 / 64f), 1f)))) * (1f + (0.22f * _e392)));
            let _e396 = transmission;
            let _e397 = stepStops;
            let _e399 = density;
            nextT = (_e396 * exp2((-(_e397) * _e399)));
            let _e403 = lightA;
            let _e404 = pos;
            da = (_e403 - _e404);
            let _e406 = lightB;
            let _e407 = pos;
            db = (_e406 - _e407);
            let _e409 = da;
            let _e410 = da;
            fallA = (16384f / (16384f + dot(_e409, _e410)));
            let _e414 = db;
            let _e415 = db;
            fallB = (16384f / (16384f + dot(_e414, _e415)));
            let _e420 = p[3u];
            let _e421 = fallA;
            let _e423 = direction;
            let _e424 = da;
            let _e427 = fallA;
            let _e434 = q[3u];
            let _e435 = fallB;
            let _e437 = direction;
            let _e438 = db;
            let _e441 = fallB;
            direct = (((_e420 * _e421) * (1f + (((0.65f * dot(_e423, _e424)) * sqrt(_e427)) / 128f))) + ((_e434 * _e435) * (1f + (((0.65f * dot(_e437, _e438)) * sqrt(_e441)) / 128f))));
            let _e449 = p[3u];
            let _e451 = q[3u];
            let _e455 = direct;
            source = ((1f - (0.12f * max(_e449, _e451))) + (1.1f * _e455));
            let _e458 = transmission;
            let _e459 = nextT;
            let _e461 = source;
            let _e463 = scatter;
            scatter = (_e463 + ((_e458 - _e459) * _e461));
            let _e465 = (*lamp);
            let _e467 = pos;
            toLamp = (_e465.xyz - _e467);
            let _e469 = toLamp;
            let _e470 = toLamp;
            d2_ = dot(_e469, _e470);
            let _e473 = (*lamp)[3u];
            let _e474 = (_e473 > 0f);
            phi_790_ = _e474;
            if _e474 {
                let _e475 = d2_;
                let _e477 = (*lamp)[3u];
                let _e479 = (*lamp)[3u];
                phi_790_ = (_e475 < (_e477 * _e479));
            }
            let _e483 = phi_790_;
            if _e483 {
                let _e484 = pos;
                let _e485 = gridLo;
                let _e487 = gridScale;
                uv_1 = clamp((((_e484 - _e485) * _e487) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e491 = uv_1;
                cell = min(floor(_e491), vec3<f32>(6f, 6f, 1f));
                let _e494 = uv_1;
                let _e495 = cell;
                w = (_e494 - _e495);
                let _e498 = cell[0u];
                x = i32(_e498);
                let _e500 = x;
                if (_e500 < 4i) {
                    let _e502 = x;
                    let _e505 = (*maskA)[(_e502 & 3i)];
                    local = _e505;
                } else {
                    let _e506 = x;
                    let _e509 = (*maskB)[(_e506 & 3i)];
                    local = _e509;
                }
                let _e510 = local;
                a0_ = _e510;
                let _e511 = x;
                if (_e511 < 3i) {
                    let _e513 = x;
                    let _e517 = (*maskA)[((_e513 + 1i) & 3i)];
                    local_1 = _e517;
                } else {
                    let _e518 = x;
                    let _e522 = (*maskB)[((_e518 + 1i) & 3i)];
                    local_1 = _e522;
                }
                let _e523 = local_1;
                a1_ = _e523;
                let _e524 = a0_;
                let _e525 = a1_;
                let _e526 = a0_;
                let _e527 = a1_;
                let _e530 = cell[1u];
                let _e533 = cell[2u];
                packedBits = ((vec4<f32>(_e524, _e525, _e526, _e527) * exp2((-(_e530) - (8f * _e533)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e539 = packedBits;
                bits = floor(_e539);
                let _e541 = bits;
                shifted = floor((_e541 * 0.5f));
                let _e544 = bits;
                let _e545 = shifted;
                let _e548 = shifted;
                let _e549 = shifted;
                let _e555 = w[1u];
                vis = mix((_e544 - (_e545 * 2f)), (_e548 - (floor((_e549 * 0.5f)) * 2f)), vec4(_e555));
                let _e558 = vis;
                let _e560 = vis;
                let _e563 = w[0u];
                slices = mix(_e558.xz, _e560.yw, vec2(_e563));
                let _e567 = slices[0u];
                let _e569 = slices[1u];
                let _e571 = w[2u];
                visibility = mix(_e567, _e569, _e571);
                let _e573 = d2_;
                let _e575 = (*lamp)[3u];
                let _e577 = (*lamp)[3u];
                radial = (1f - (_e573 / (_e575 * _e577)));
                let _e581 = direction;
                let _e582 = toLamp;
                let _e584 = d2_;
                mu = (dot(_e581, _e582) / sqrt((_e584 + 64f)));
                let _e588 = mu;
                denom = (1.2025f - (0.9f * _e588));
                let _e591 = denom;
                let _e592 = denom;
                phase = (0.7975f / (_e591 * sqrt(_e592)));
                let _e596 = transmission;
                let _e597 = nextT;
                let _e599 = visibility;
                let _e601 = radial;
                let _e603 = radial;
                let _e605 = phase;
                let _e607 = shaft;
                shaft = (_e607 + (((((_e596 - _e597) * _e599) * _e601) * _e603) * _e605));
            }
            let _e609 = nextT;
            transmission = _e609;
            continue;
        } else {
            break;
        }
        continuing {
            let _e610 = i;
            i = (_e610 + 1i);
        }
    }
    let _e612 = transmission;
    let _e613 = scatter;
    let _e614 = shaft;
    return vec3<f32>(_e612, _e613, _e614);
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
    var frag_color1_: vec4<f32>;
    var param_16: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var sampledColor1_: vec4<f32>;
    var param_20: u32;
    var param_21: vec2<f32>;
    var param_22: i32;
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
    var param_23: f32;
    var param_24: vec4<f32>;
    var phi_1260_: bool;

    let _e181 = unnamed.fogEyeT[3u];
    if (_e181 > 0f) {
        let _e183 = fog_tex_coord_1;
        let _e185 = unnamed.fogEyeT;
        let _e189 = unnamed.fogEyeT;
        param_7 = _e189.xyz;
        param_8 = (_e183 - _e185.xyz);
        let _e192 = unnamed.fogDistanceVector;
        param_9 = _e192;
        let _e194 = unnamed.fogDepthVector;
        param_10 = _e194;
        let _e197 = unnamed.fogEyeT[3u];
        param_11 = _e197;
        let _e199 = unnamed.fogLamp;
        param_12 = _e199;
        let _e201 = unnamed.fogMaskA;
        param_13 = _e201;
        let _e203 = unnamed.fogMaskB;
        param_14 = _e203;
        let _e204 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e204;
        let _e206 = transfer[0u];
        opacity = (1f - _e206);
        let _e209 = unnamed.fogColor;
        let _e212 = transfer[1u];
        let _e215 = unnamed.fogRgb;
        let _e218 = transfer[2u];
        let _e221 = opacity;
        let _e224 = (((_e209.xyz * _e212) + (_e215.xyz * _e218)) / vec3(max(_e221, 0.000001f)));
        let _e225 = opacity;
        let _e228 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e224.x, _e224.y, _e224.z, (_e225 * _e228));
    } else {
        let _e237 = unnamed.packed_indices[0i][3u];
        let _e243 = unnamed.packed_indices[0i][3u];
        let _e248 = fog_tex_coord_1;
        let _e250 = textureSample(wired_bindless_images[(_e237 & 4095u)], wired_bindless_samplers[((_e243 >> bitcast<u32>(12i)) & 255u)], _e248.xy);
        let _e252 = unnamed.fogColor;
        fog = (_e250 * _e252);
    }
    let _e254 = frag_color0In_1;
    param_15 = _e254.xyz;
    let _e256 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e258 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e256.x, _e256.y, _e256.z, _e258);
    let _e263 = frag_color1In_1;
    param_16 = _e263.xyz;
    let _e265 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e267 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e265.x, _e265.y, _e265.z, _e267);
    param_17 = 0u;
    let _e272 = frag_tex_coord0_1;
    param_18 = _e272;
    param_19 = 0i;
    let _e273 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor0_ = _e273;
    param_20 = 1u;
    let _e274 = frag_tex_coord1_1;
    param_21 = _e274;
    param_22 = 1i;
    let _e275 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_20), (&param_21), (&param_22));
    sampledColor1_ = _e275;
    let _e276 = sampledColor0_;
    let _e277 = frag_color0_;
    color0_ = (_e276 * _e277);
    if override_type_3_2 {
        let _e279 = sampledColor1_;
        let _e280 = frag_color1_;
        color1_ = (_e279 * _e280);
        let _e282 = color0_;
        let _e284 = color1_;
        let _e286 = (_e282.xyz + _e284.xyz);
        let _e288 = color0_[3u];
        let _e290 = color1_[3u];
        base = vec4<f32>(_e286.x, _e286.y, _e286.z, (_e288 * _e290));
    } else {
        if override_type_3_3 {
            let _e296 = sampledColor1_;
            let _e297 = frag_color1_;
            color1_1 = (_e296 * _e297);
            let _e300 = color0_[3u];
            let _e301 = color0_;
            color0_ = (_e301 * _e300);
            let _e304 = color1_1[3u];
            let _e305 = color1_1;
            color1_1 = (_e305 * _e304);
            let _e307 = color0_;
            let _e309 = color1_1;
            let _e311 = (_e307.xyz + _e309.xyz);
            let _e313 = color0_[3u];
            let _e315 = color1_1[3u];
            base = vec4<f32>(_e311.x, _e311.y, _e311.z, (_e313 * _e315));
        } else {
            if override_type_3_4 {
                let _e321 = sampledColor1_;
                let _e322 = frag_color1_;
                color1_2 = (_e321 * _e322);
                let _e325 = color0_[3u];
                let _e327 = color0_;
                color0_ = (_e327 * (1f - _e325));
                let _e330 = color1_2[3u];
                let _e332 = color1_2;
                color1_2 = (_e332 * (1f - _e330));
                let _e334 = color0_;
                let _e336 = color1_2;
                let _e338 = (_e334.xyz + _e336.xyz);
                let _e340 = color0_[3u];
                let _e342 = color1_2[3u];
                base = vec4<f32>(_e338.x, _e338.y, _e338.z, (_e340 * _e342));
            } else {
                if override_type_3_5 {
                    let _e348 = sampledColor1_;
                    let _e349 = frag_color1_;
                    color1_3 = (_e348 * _e349);
                    let _e351 = color0_;
                    let _e352 = color1_3;
                    let _e354 = color1_3[3u];
                    base = mix(_e351, _e352, vec4(_e354));
                } else {
                    if override_type_3_6 {
                        let _e357 = sampledColor1_;
                        let _e358 = frag_color1_;
                        color1_4 = (_e357 * _e358);
                        let _e360 = color1_4;
                        let _e361 = color0_;
                        let _e363 = color1_4[3u];
                        base = mix(_e360, _e361, vec4(_e363));
                    } else {
                        if override_type_3_7 {
                            let _e366 = sampledColor1_;
                            let _e367 = frag_color1_;
                            color1_5 = (_e366 * _e367);
                            let _e369 = color1_5;
                            let _e371 = color1_5[3u];
                            let _e374 = color0_;
                            base = ((_e369 + vec4(_e371)) * _e374);
                        } else {
                            let _e376 = sampledColor1_;
                            let _e377 = frag_color1_;
                            color1_6 = (_e376 * _e377);
                            let _e379 = color0_;
                            let _e381 = color1_6;
                            let _e383 = (_e379.xyz * _e381.xyz);
                            base[0u] = _e383.x;
                            base[1u] = _e383.y;
                            base[2u] = _e383.z;
                            let _e391 = color0_[3u];
                            let _e393 = color1_6[3u];
                            base[3u] = (_e391 * _e393);
                        }
                    }
                }
            }
        }
    }
    phi_1260_ = override_type_3_8;
    if override_type_3_8 {
        let _e397 = unnamed.worldLightParams;
        phi_1260_ = any((_e397.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e402 = phi_1260_;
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
    let _e451 = color0_;
    let _e454 = unnamed.emissionRadiance;
    let _e457 = base;
    let _e459 = (_e457.xyz + (_e451.xyz * _e454.xyz));
    base[0u] = _e459.x;
    base[1u] = _e459.y;
    base[2u] = _e459.z;
    let _e466 = wired_advanced_fog_enabled_u0028_();
    if _e466 {
        let _e467 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e467;
        if override_type_3_9 {
            let _e468 = fogAmount;
            let _e470 = base;
            let _e472 = (_e470.xyz * (1f - _e468));
            base[0u] = _e472.x;
            base[1u] = _e472.y;
            base[2u] = _e472.z;
        } else {
            if override_type_3_10 {
                let _e479 = fogAmount;
                let _e481 = base;
                base = (_e481 * (1f - _e479));
            } else {
                if override_type_3_11 {
                    let _e483 = fogAmount;
                    let _e486 = base[3u];
                    base[3u] = (_e486 * (1f - _e483));
                } else {
                    let _e489 = base;
                    let _e492 = unnamed.advancedFogColorDensity;
                    let _e494 = fogAmount;
                    let _e496 = mix(_e489.xyz, _e492.xyz, vec3(_e494));
                    base[0u] = _e496.x;
                    base[1u] = _e496.y;
                    base[2u] = _e496.z;
                }
            }
        }
    } else {
        if override_type_3_12 {
            let _e503 = base;
            let _e506 = fog[3u];
            let _e508 = (_e503.xyz * (1f - _e506));
            base[0u] = _e508.x;
            base[1u] = _e508.y;
            base[2u] = _e508.z;
        } else {
            if override_type_3_13 {
                let _e515 = base;
                let _e517 = fog[3u];
                base = (_e515 * (1f - _e517));
            } else {
                if override_type_3_14 {
                    let _e521 = base[3u];
                    let _e523 = fog[3u];
                    base[3u] = (_e521 * (1f - _e523));
                } else {
                    let _e527 = base;
                    let _e528 = fog;
                    let _e530 = fog[3u];
                    base = mix(_e527, _e528, vec4(_e530));
                }
            }
        }
    }
    if override_type_3_15 {
        let _e534 = base[3u];
        if (_e534 == 0f) {
            discard;
        }
    } else {
        if override_type_3_16 {
            let _e536 = base;
            let _e538 = base;
            if (dot(_e536.xyz, _e538.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e542 = base;
    out_color = _e542;
    param_23 = 1f;
    let _e543 = base;
    param_24 = _e543;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_23), (&param_24));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
