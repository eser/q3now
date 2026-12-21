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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_90_: bool;

    let _e134 = (*value);
    let _e135 = (*value);
    let _e137 = all((_e134 == _e135));
    phi_90_ = _e137;
    if _e137 {
        let _e138 = (*value);
        phi_90_ = all((abs(_e138) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e143 = phi_90_;
    return _e143;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_75_: bool;

    let _e134 = (*value_1);
    let _e135 = (*value_1);
    let _e137 = all((_e134 == _e135));
    phi_75_ = _e137;
    if _e137 {
        let _e138 = (*value_1);
        phi_75_ = all((abs(_e138) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e143 = phi_75_;
    return _e143;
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
    let _e145 = temporalOutcome_1;
    let _e146 = (_e145 != 1u);
    phi_114_ = _e146;
    if !(_e146) {
        let _e148 = temporalCurrentClip_1;
        param = _e148;
        let _e149 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_114_ = !(_e149);
    }
    let _e152 = phi_114_;
    phi_123_ = _e152;
    if !(_e152) {
        let _e154 = temporalPreviousClip_1;
        param_1 = _e154;
        let _e155 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_123_ = !(_e155);
    }
    let _e158 = phi_123_;
    phi_133_ = _e158;
    if !(_e158) {
        let _e161 = temporalCurrentClip_1[3u];
        phi_133_ = (_e161 <= 0.000001f);
    }
    let _e164 = phi_133_;
    phi_140_ = _e164;
    if !(_e164) {
        let _e167 = temporalPreviousClip_1[3u];
        phi_140_ = (_e167 <= 0.000001f);
    }
    let _e170 = phi_140_;
    if _e170 {
        return;
    }
    let _e171 = temporalCurrentClip_1;
    let _e174 = temporalCurrentClip_1[3u];
    currentNdc = (_e171.xy / vec2(_e174));
    let _e177 = temporalPreviousClip_1;
    let _e180 = temporalPreviousClip_1[3u];
    previousNdc = (_e177.xy / vec2(_e180));
    let _e183 = currentNdc;
    param_2 = _e183;
    let _e184 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e185 = !(_e184);
    phi_169_ = _e185;
    if !(_e185) {
        let _e187 = previousNdc;
        param_3 = _e187;
        let _e188 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_169_ = !(_e188);
    }
    let _e191 = phi_169_;
    if _e191 {
        return;
    }
    let _e192 = currentNdc;
    currentUv = ((_e192 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e195 = previousNdc;
    previousUv = ((_e195 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e198 = currentUv;
    let _e199 = previousUv;
    velocity = (_e198 - _e199);
    let _e201 = velocity;
    param_4 = _e201;
    let _e202 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e202) {
        return;
    }
    let _e204 = velocity;
    out_temporal_velocity = _e204;
    let _e205 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e205, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e136 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e136 + 0.5f));
    let _e141 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e143 = fogType;
    let _e146 = fogType;
    return (((_e141 > 0.5f) && (_e143 >= 1i)) && (_e146 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e136 = wired_advanced_fog_enabled_u0028_();
    if !(_e136) {
        return 0f;
    }
    let _e139 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e139, 0.000001f));
    let _e144 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e144 + 0.5f));
    let _e147 = fogType_1;
    if (_e147 == 1i) {
        let _e151 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e151 <= 0f) {
            return 0f;
        }
        let _e153 = viewDepth;
        let _e156 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e153 / _e156), 0f, 1f);
    }
    let _e161 = unnamed.advancedFogColorDensity[3u];
    let _e163 = viewDepth;
    opticalDepth = (max(_e161, 0f) * _e163);
    let _e165 = fogType_1;
    if (_e165 == 2i) {
        let _e167 = opticalDepth;
        return clamp((1f - exp(-(_e167))), 0f, 1f);
    }
    let _e172 = opticalDepth;
    let _e173 = opticalDepth;
    return clamp((1f - exp(-((_e172 * _e173)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e136 = (*rgb);
    let _e139 = unnamed.worldLightParams[0u];
    boosted = (_e136 * _e139);
    let _e142 = boosted[0u];
    let _e144 = boosted[1u];
    let _e146 = boosted[2u];
    peak = max(_e142, max(_e144, _e146));
    let _e149 = peak;
    if (_e149 > 1f) {
        let _e151 = peak;
        let _e152 = boosted;
        boosted = (_e152 / vec3(_e151));
    }
    let _e155 = boosted;
    return _e155;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e137 = (*c);
    (*c) = max(_e137, vec3<f32>(0f, 0f, 0f));
    let _e139 = (*c);
    cutoff = (_e139 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e141 = (*c);
    lo = (_e141 / vec3(12.92f));
    let _e144 = (*c);
    hi = pow(((_e144 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e149 = hi;
    let _e150 = lo;
    let _e151 = cutoff;
    return mix(_e149, _e150, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e151));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e139 = (*role);
    let _e141 = (*role);
    let _e146 = unnamed.packed_indices[(_e139 / 4u)][(_e141 % 4u)];
    let _e149 = (*role);
    let _e151 = (*role);
    let _e156 = unnamed.packed_indices[(_e149 / 4u)][(_e151 % 4u)];
    let _e161 = (*uv);
    let _e162 = textureSample(wired_bindless_images[(_e146 & 4095u)], wired_bindless_samplers[((_e156 >> bitcast<u32>(12i)) & 255u)], _e161);
    c_1 = _e162;
    let _e163 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e163))) == 0i) {
        let _e168 = c_1;
        param_5 = _e168.xyz;
        let _e170 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e170.x;
        c_1[1u] = _e170.y;
        c_1[2u] = _e170.z;
    }
    let _e177 = (*slot);
    if (lightmap_slot == (_e177 + 1i)) {
        let _e180 = c_1;
        param_6 = _e180.xyz;
        let _e182 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e182.x;
        c_1[1u] = _e182.y;
        c_1[2u] = _e182.z;
    }
    let _e189 = c_1;
    return _e189;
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

    let _e201 = (*lower);
    lo_1 = _e201.xyz;
    let _e203 = (*upper);
    hi_1 = _e203.xyz;
    let _e205 = (*ray);
    let _e208 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e205)) / max(abs(_e208), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e212 = lo_1;
    let _e213 = (*eye);
    let _e215 = inv;
    a = ((_e212 - _e213) * _e215);
    let _e217 = hi_1;
    let _e218 = (*eye);
    let _e220 = inv;
    b = ((_e217 - _e218) * _e220);
    let _e222 = a;
    let _e223 = b;
    nearT = min(_e222, _e223);
    let _e225 = a;
    let _e226 = b;
    farT = max(_e225, _e226);
    let _e229 = nearT[0u];
    let _e231 = nearT[1u];
    let _e233 = nearT[2u];
    enter = max(0f, max(_e229, max(_e231, _e233)));
    let _e238 = farT[0u];
    let _e240 = farT[1u];
    let _e242 = farT[2u];
    leave = min(1f, min(_e238, min(_e240, _e242)));
    let _e246 = leave;
    let _e247 = enter;
    if (_e246 <= _e247) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e250 = (*lower)[3u];
    let _e252 = scale;
    p = floor((vec4(_e250) / _e252));
    let _e256 = (*upper)[3u];
    let _e258 = scale;
    q = floor((vec4(_e256) / _e258));
    let _e261 = p;
    let _e262 = p;
    p = ((_e261 - (floor((_e262 / vec4(64f))) * 64f)) / vec4(63f));
    let _e270 = q;
    let _e271 = q;
    q = ((_e270 - (floor((_e271 / vec4(64f))) * 64f)) / vec4(63f));
    let _e279 = hi_1;
    let _e280 = lo_1;
    extent = ((_e279 - _e280) + vec3<f32>(0f, 0f, 128f));
    let _e283 = lo_1;
    let _e284 = p;
    let _e286 = extent;
    lightA = (_e283 + (_e284.xyz * _e286));
    let _e289 = lo_1;
    let _e290 = q;
    let _e292 = extent;
    lightB = (_e289 + (_e290.xyz * _e292));
    let _e296 = hi_1[2u];
    let _e298 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e296 - _e298) * 0.4f)));
    let _e303 = (*ray);
    distanceToSurface = max(length(_e303), 0.0001f);
    let _e306 = (*ray);
    let _e307 = distanceToSurface;
    direction = (_e306 / vec3(_e307));
    let _e310 = leave;
    let _e311 = enter;
    strideT = ((_e310 - _e311) * 0.25f);
    let _e314 = distanceToSurface;
    let _e315 = strideT;
    let _e317 = (*extinction);
    stepStops = ((_e314 * _e315) * _e317);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e319 = lo_1;
    let _e320 = (*lamp);
    let _e323 = (*lamp)[3u];
    gridLo = max(_e319, (_e320.xyz - vec3(_e323)));
    let _e327 = hi_1;
    let _e328 = (*lamp);
    let _e331 = (*lamp)[3u];
    gridHi = min(_e327, (_e328.xyz + vec3(_e331)));
    let _e335 = gridHi;
    let _e336 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e335 - _e336), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e340 = i;
        if (_e340 < 4i) {
            let _e342 = (*eye);
            let _e343 = (*ray);
            let _e344 = enter;
            let _e345 = i;
            let _e348 = strideT;
            pos = (_e342 + (_e343 * (_e344 + ((f32(_e345) + 0.5f) * _e348))));
            let _e354 = hi_1[2u];
            let _e356 = pos[2u];
            height = max((_e354 - _e356), 0f);
            let _e359 = pos;
            fold = sin(dot(_e359, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e362 = fold;
            let _e363 = pos;
            let _e365 = fold;
            strata = (_e362 * sin((dot(_e363, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e365)));
            let _e369 = height;
            let _e370 = strata;
            layer = max(0f, (_e369 * (1f + (0.32f * _e370))));
            let _e375 = edge;
            let _e376 = layer;
            let _e378 = height;
            let _e384 = strata;
            density = ((smoothstep(0f, _e375, _e376) * (0.78f + (0.42f * min((_e378 / 64f), 1f)))) * (1f + (0.22f * _e384)));
            let _e388 = transmission;
            let _e389 = stepStops;
            let _e391 = density;
            nextT = (_e388 * exp2((-(_e389) * _e391)));
            let _e395 = lightA;
            let _e396 = pos;
            da = (_e395 - _e396);
            let _e398 = lightB;
            let _e399 = pos;
            db = (_e398 - _e399);
            let _e401 = da;
            let _e402 = da;
            fallA = (16384f / (16384f + dot(_e401, _e402)));
            let _e406 = db;
            let _e407 = db;
            fallB = (16384f / (16384f + dot(_e406, _e407)));
            let _e412 = p[3u];
            let _e413 = fallA;
            let _e415 = direction;
            let _e416 = da;
            let _e419 = fallA;
            let _e426 = q[3u];
            let _e427 = fallB;
            let _e429 = direction;
            let _e430 = db;
            let _e433 = fallB;
            direct = (((_e412 * _e413) * (1f + (((0.65f * dot(_e415, _e416)) * sqrt(_e419)) / 128f))) + ((_e426 * _e427) * (1f + (((0.65f * dot(_e429, _e430)) * sqrt(_e433)) / 128f))));
            let _e441 = p[3u];
            let _e443 = q[3u];
            let _e447 = direct;
            source = ((1f - (0.12f * max(_e441, _e443))) + (1.1f * _e447));
            let _e450 = transmission;
            let _e451 = nextT;
            let _e453 = source;
            let _e455 = scatter;
            scatter = (_e455 + ((_e450 - _e451) * _e453));
            let _e457 = (*lamp);
            let _e459 = pos;
            toLamp = (_e457.xyz - _e459);
            let _e461 = toLamp;
            let _e462 = toLamp;
            d2_ = dot(_e461, _e462);
            let _e465 = (*lamp)[3u];
            let _e466 = (_e465 > 0f);
            phi_790_ = _e466;
            if _e466 {
                let _e467 = d2_;
                let _e469 = (*lamp)[3u];
                let _e471 = (*lamp)[3u];
                phi_790_ = (_e467 < (_e469 * _e471));
            }
            let _e475 = phi_790_;
            if _e475 {
                let _e476 = pos;
                let _e477 = gridLo;
                let _e479 = gridScale;
                uv_1 = clamp((((_e476 - _e477) * _e479) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e483 = uv_1;
                cell = min(floor(_e483), vec3<f32>(6f, 6f, 1f));
                let _e486 = uv_1;
                let _e487 = cell;
                w = (_e486 - _e487);
                let _e490 = cell[0u];
                x = i32(_e490);
                let _e492 = x;
                if (_e492 < 4i) {
                    let _e494 = x;
                    let _e497 = (*maskA)[(_e494 & 3i)];
                    local = _e497;
                } else {
                    let _e498 = x;
                    let _e501 = (*maskB)[(_e498 & 3i)];
                    local = _e501;
                }
                let _e502 = local;
                a0_ = _e502;
                let _e503 = x;
                if (_e503 < 3i) {
                    let _e505 = x;
                    let _e509 = (*maskA)[((_e505 + 1i) & 3i)];
                    local_1 = _e509;
                } else {
                    let _e510 = x;
                    let _e514 = (*maskB)[((_e510 + 1i) & 3i)];
                    local_1 = _e514;
                }
                let _e515 = local_1;
                a1_ = _e515;
                let _e516 = a0_;
                let _e517 = a1_;
                let _e518 = a0_;
                let _e519 = a1_;
                let _e522 = cell[1u];
                let _e525 = cell[2u];
                packedBits = ((vec4<f32>(_e516, _e517, _e518, _e519) * exp2((-(_e522) - (8f * _e525)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e531 = packedBits;
                bits = floor(_e531);
                let _e533 = bits;
                shifted = floor((_e533 * 0.5f));
                let _e536 = bits;
                let _e537 = shifted;
                let _e540 = shifted;
                let _e541 = shifted;
                let _e547 = w[1u];
                vis = mix((_e536 - (_e537 * 2f)), (_e540 - (floor((_e541 * 0.5f)) * 2f)), vec4(_e547));
                let _e550 = vis;
                let _e552 = vis;
                let _e555 = w[0u];
                slices = mix(_e550.xz, _e552.yw, vec2(_e555));
                let _e559 = slices[0u];
                let _e561 = slices[1u];
                let _e563 = w[2u];
                visibility = mix(_e559, _e561, _e563);
                let _e565 = d2_;
                let _e567 = (*lamp)[3u];
                let _e569 = (*lamp)[3u];
                radial = (1f - (_e565 / (_e567 * _e569)));
                let _e573 = direction;
                let _e574 = toLamp;
                let _e576 = d2_;
                mu = (dot(_e573, _e574) / sqrt((_e576 + 64f)));
                let _e580 = mu;
                denom = (1.2025f - (0.9f * _e580));
                let _e583 = denom;
                let _e584 = denom;
                phase = (0.7975f / (_e583 * sqrt(_e584)));
                let _e588 = transmission;
                let _e589 = nextT;
                let _e591 = visibility;
                let _e593 = radial;
                let _e595 = radial;
                let _e597 = phase;
                let _e599 = shaft;
                shaft = (_e599 + (((((_e588 - _e589) * _e591) * _e593) * _e595) * _e597));
            }
            let _e601 = nextT;
            transmission = _e601;
            continue;
        } else {
            break;
        }
        continuing {
            let _e602 = i;
            i = (_e602 + 1i);
        }
    }
    let _e604 = transmission;
    let _e605 = scatter;
    let _e606 = shaft;
    return vec3<f32>(_e604, _e605, _e606);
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
    var sampledColor0_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var sampledColor1_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_21: f32;
    var param_22: vec4<f32>;
    var phi_1143_: bool;

    let _e165 = unnamed.fogEyeT[3u];
    if (_e165 > 0f) {
        let _e167 = fog_tex_coord_1;
        let _e169 = unnamed.fogEyeT;
        let _e173 = unnamed.fogEyeT;
        param_7 = _e173.xyz;
        param_8 = (_e167 - _e169.xyz);
        let _e176 = unnamed.fogDistanceVector;
        param_9 = _e176;
        let _e178 = unnamed.fogDepthVector;
        param_10 = _e178;
        let _e181 = unnamed.fogEyeT[3u];
        param_11 = _e181;
        let _e183 = unnamed.fogLamp;
        param_12 = _e183;
        let _e185 = unnamed.fogMaskA;
        param_13 = _e185;
        let _e187 = unnamed.fogMaskB;
        param_14 = _e187;
        let _e188 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e188;
        let _e190 = transfer[0u];
        opacity = (1f - _e190);
        let _e193 = unnamed.fogColor;
        let _e196 = transfer[1u];
        let _e199 = unnamed.fogRgb;
        let _e202 = transfer[2u];
        let _e205 = opacity;
        let _e208 = (((_e193.xyz * _e196) + (_e199.xyz * _e202)) / vec3(max(_e205, 0.000001f)));
        let _e209 = opacity;
        let _e212 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e208.x, _e208.y, _e208.z, (_e209 * _e212));
    } else {
        let _e221 = unnamed.packed_indices[0i][3u];
        let _e227 = unnamed.packed_indices[0i][3u];
        let _e232 = fog_tex_coord_1;
        let _e234 = textureSample(wired_bindless_images[(_e221 & 4095u)], wired_bindless_samplers[((_e227 >> bitcast<u32>(12i)) & 255u)], _e232.xy);
        let _e236 = unnamed.fogColor;
        fog = (_e234 * _e236);
    }
    param_15 = 0u;
    let _e238 = frag_tex_coord0_1;
    param_16 = _e238;
    param_17 = 0i;
    let _e239 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e239;
    param_18 = 1u;
    let _e240 = frag_tex_coord1_1;
    param_19 = _e240;
    param_20 = 1i;
    let _e241 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor1_ = _e241;
    let _e242 = sampledColor0_;
    color0_ = _e242;
    if override_type_3_ {
        let _e243 = sampledColor1_;
        color1_ = _e243;
        let _e244 = color0_;
        let _e246 = color1_;
        let _e248 = (_e244.xyz + _e246.xyz);
        let _e250 = color0_[3u];
        let _e252 = color1_[3u];
        base = vec4<f32>(_e248.x, _e248.y, _e248.z, (_e250 * _e252));
    } else {
        if override_type_3_1 {
            let _e258 = sampledColor1_;
            color1_1 = _e258;
            let _e259 = color0_;
            let _e261 = color1_1;
            let _e263 = (_e259.xyz + _e261.xyz);
            let _e265 = color0_[3u];
            let _e267 = color1_1[3u];
            base = vec4<f32>(_e263.x, _e263.y, _e263.z, (_e265 * _e267));
        } else {
            let _e273 = sampledColor1_;
            color1_2 = _e273;
            let _e274 = color0_;
            let _e276 = color1_2;
            let _e278 = (_e274.xyz * _e276.xyz);
            base[0u] = _e278.x;
            base[1u] = _e278.y;
            base[2u] = _e278.z;
            let _e286 = color0_[3u];
            let _e288 = color1_2[3u];
            base[3u] = (_e286 * _e288);
        }
    }
    phi_1143_ = override_type_3_2;
    if override_type_3_2 {
        let _e292 = unnamed.worldLightParams;
        phi_1143_ = any((_e292.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e297 = phi_1143_;
    if _e297 {
        let _e300 = unnamed.worldLightParams[1u];
        wetness = clamp(_e300, 0f, 1f);
        let _e304 = unnamed.worldLightParams[2u];
        frost = clamp(_e304, 0f, 1f);
        let _e306 = base;
        luminance = dot(_e306.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e309 = wetness;
        let _e311 = base;
        let _e313 = (_e311.xyz * mix(1f, 0.82f, _e309));
        base[0u] = _e313.x;
        base[1u] = _e313.y;
        base[2u] = _e313.z;
        let _e320 = base;
        let _e322 = luminance;
        let _e324 = luminance;
        let _e326 = luminance;
        let _e328 = frost;
        let _e331 = mix(_e320.xyz, vec3<f32>((_e322 * 0.88f), (_e324 * 0.94f), _e326), vec3((_e328 * 0.55f)));
        base[0u] = _e331.x;
        base[1u] = _e331.y;
        base[2u] = _e331.z;
    }
    let _e340 = unnamed.materialFactors[0u];
    if (_e340 >= 0f) {
        let _e343 = unnamed.materialBaseColor;
        let _e344 = base;
        base = (_e344 * _e343);
    }
    let _e346 = color0_;
    let _e349 = unnamed.emissionRadiance;
    let _e352 = base;
    let _e354 = (_e352.xyz + (_e346.xyz * _e349.xyz));
    base[0u] = _e354.x;
    base[1u] = _e354.y;
    base[2u] = _e354.z;
    let _e361 = wired_advanced_fog_enabled_u0028_();
    if _e361 {
        let _e362 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e362;
        if override_type_3_3 {
            let _e363 = fogAmount;
            let _e365 = base;
            let _e367 = (_e365.xyz * (1f - _e363));
            base[0u] = _e367.x;
            base[1u] = _e367.y;
            base[2u] = _e367.z;
        } else {
            if override_type_3_4 {
                let _e374 = fogAmount;
                let _e376 = base;
                base = (_e376 * (1f - _e374));
            } else {
                if override_type_3_5 {
                    let _e378 = fogAmount;
                    let _e381 = base[3u];
                    base[3u] = (_e381 * (1f - _e378));
                } else {
                    let _e384 = base;
                    let _e387 = unnamed.advancedFogColorDensity;
                    let _e389 = fogAmount;
                    let _e391 = mix(_e384.xyz, _e387.xyz, vec3(_e389));
                    base[0u] = _e391.x;
                    base[1u] = _e391.y;
                    base[2u] = _e391.z;
                }
            }
        }
    } else {
        if override_type_3_6 {
            let _e398 = base;
            let _e401 = fog[3u];
            let _e403 = (_e398.xyz * (1f - _e401));
            base[0u] = _e403.x;
            base[1u] = _e403.y;
            base[2u] = _e403.z;
        } else {
            if override_type_3_7 {
                let _e410 = base;
                let _e412 = fog[3u];
                base = (_e410 * (1f - _e412));
            } else {
                if override_type_3_8 {
                    let _e416 = base[3u];
                    let _e418 = fog[3u];
                    base[3u] = (_e416 * (1f - _e418));
                } else {
                    let _e422 = base;
                    let _e423 = fog;
                    let _e425 = fog[3u];
                    base = mix(_e422, _e423, vec4(_e425));
                }
            }
        }
    }
    if override_type_3_9 {
        let _e429 = base[3u];
        if (_e429 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e431 = base;
            let _e433 = base;
            if (dot(_e431.xyz, _e433.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e437 = base;
    out_color = _e437;
    param_21 = 1f;
    let _e438 = base;
    param_22 = _e438;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
