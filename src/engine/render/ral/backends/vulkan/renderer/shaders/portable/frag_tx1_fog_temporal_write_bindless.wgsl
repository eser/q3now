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
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot == 1i);
override override_type_3_5: bool = (lightmap_slot == 2i);
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_97_: bool;

    let _e154 = (*value);
    let _e155 = (*value);
    let _e157 = all((_e154 == _e155));
    phi_97_ = _e157;
    if _e157 {
        let _e158 = (*value);
        phi_97_ = all((abs(_e158) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e163 = phi_97_;
    return _e163;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_82_: bool;

    let _e154 = (*value_1);
    let _e155 = (*value_1);
    let _e157 = all((_e154 == _e155));
    phi_82_ = _e157;
    if _e157 {
        let _e158 = (*value_1);
        phi_82_ = all((abs(_e158) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e163 = phi_82_;
    return _e163;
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
    var phi_121_: bool;
    var phi_130_: bool;
    var phi_140_: bool;
    var phi_147_: bool;
    var phi_176_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e165 = temporalOutcome_1;
    let _e166 = (_e165 != 1u);
    phi_121_ = _e166;
    if !(_e166) {
        let _e168 = temporalCurrentClip_1;
        param = _e168;
        let _e169 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_121_ = !(_e169);
    }
    let _e172 = phi_121_;
    phi_130_ = _e172;
    if !(_e172) {
        let _e174 = temporalPreviousClip_1;
        param_1 = _e174;
        let _e175 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_130_ = !(_e175);
    }
    let _e178 = phi_130_;
    phi_140_ = _e178;
    if !(_e178) {
        let _e181 = temporalCurrentClip_1[3u];
        phi_140_ = (_e181 <= 0.000001f);
    }
    let _e184 = phi_140_;
    phi_147_ = _e184;
    if !(_e184) {
        let _e187 = temporalPreviousClip_1[3u];
        phi_147_ = (_e187 <= 0.000001f);
    }
    let _e190 = phi_147_;
    if _e190 {
        return;
    }
    let _e191 = temporalCurrentClip_1;
    let _e194 = temporalCurrentClip_1[3u];
    currentNdc = (_e191.xy / vec2(_e194));
    let _e197 = temporalPreviousClip_1;
    let _e200 = temporalPreviousClip_1[3u];
    previousNdc = (_e197.xy / vec2(_e200));
    let _e203 = currentNdc;
    param_2 = _e203;
    let _e204 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e205 = !(_e204);
    phi_176_ = _e205;
    if !(_e205) {
        let _e207 = previousNdc;
        param_3 = _e207;
        let _e208 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_176_ = !(_e208);
    }
    let _e211 = phi_176_;
    if _e211 {
        return;
    }
    let _e212 = currentNdc;
    currentUv = ((_e212 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e215 = previousNdc;
    previousUv = ((_e215 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e218 = currentUv;
    let _e219 = previousUv;
    velocity = (_e218 - _e219);
    let _e221 = velocity;
    param_4 = _e221;
    let _e222 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e222) {
        return;
    }
    let _e224 = velocity;
    out_temporal_velocity = _e224;
    let _e225 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e225, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e156 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e156 + 0.5f));
    let _e161 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e163 = fogType;
    let _e166 = fogType;
    return (((_e161 > 0.5f) && (_e163 >= 1i)) && (_e166 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e156 = wired_advanced_fog_enabled_u0028_();
    if !(_e156) {
        return 0f;
    }
    let _e159 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e159, 0.000001f));
    let _e164 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e164 + 0.5f));
    let _e167 = fogType_1;
    if (_e167 == 1i) {
        let _e171 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e171 <= 0f) {
            return 0f;
        }
        let _e173 = viewDepth;
        let _e176 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e173 / _e176), 0f, 1f);
    }
    let _e181 = unnamed.advancedFogColorDensity[3u];
    let _e183 = viewDepth;
    opticalDepth = (max(_e181, 0f) * _e183);
    let _e185 = fogType_1;
    if (_e185 == 2i) {
        let _e187 = opticalDepth;
        return clamp((1f - exp(-(_e187))), 0f, 1f);
    }
    let _e192 = opticalDepth;
    let _e193 = opticalDepth;
    return clamp((1f - exp(-((_e192 * _e193)))), 0f, 1f);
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

    let _e166 = (*hist)[1u];
    let _e167 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e166 * _e167) - 1f))));
    let _e174 = (*hist)[0u];
    raw = clamp(_e174, 0f, 1f);
    let _e176 = raw;
    let _e177 = raw;
    let _e181 = confidence;
    v = mix(1f, (_e176 * (0.35f + (0.65f * _e177))), _e181);
    let _e183 = (*tint);
    c = clamp(_e183, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e185 = c;
    let _e188 = v;
    let _e190 = c;
    let _e194 = v;
    let _e196 = c;
    let _e200 = v;
    bounce = (((((((((_e185 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e188) - (_e190 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e194) + (_e196 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e200);
    let _e202 = (*baked);
    light = dot(_e202, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e204 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e204)));
    let _e208 = weight;
    let _e210 = v;
    let _e212 = v;
    gain = (1f - (((0.72f * _e208) * _e210) * (1f - _e212)));
    let _e216 = gain;
    let _e217 = bounce;
    let _e218 = v;
    let _e221 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e217, vec3(_e218), vec3<f32>(1f, 1f, 1f)), vec3(_e221)) * _e216);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e156 = (*rgb);
    let _e159 = unnamed.worldLightParams[0u];
    boosted = (_e156 * _e159);
    let _e162 = boosted[0u];
    let _e164 = boosted[1u];
    let _e166 = boosted[2u];
    peak = max(_e162, max(_e164, _e166));
    let _e169 = peak;
    if (_e169 > 1f) {
        let _e171 = peak;
        let _e172 = boosted;
        boosted = (_e172 / vec3(_e171));
    }
    let _e175 = boosted;
    return _e175;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e157 = (*c_1);
    (*c_1) = max(_e157, vec3<f32>(0f, 0f, 0f));
    let _e159 = (*c_1);
    cutoff = (_e159 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e161 = (*c_1);
    lo = (_e161 / vec3(12.92f));
    let _e164 = (*c_1);
    hi = pow(((_e164 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e169 = hi;
    let _e170 = lo;
    let _e171 = cutoff;
    return mix(_e169, _e170, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e171));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e159 = (*role);
    let _e161 = (*role);
    let _e166 = unnamed.packed_indices[(_e159 / 4u)][(_e161 % 4u)];
    let _e169 = (*role);
    let _e171 = (*role);
    let _e176 = unnamed.packed_indices[(_e169 / 4u)][(_e171 % 4u)];
    let _e181 = (*uv);
    let _e182 = textureSample(wired_bindless_images[(_e166 & 4095u)], wired_bindless_samplers[((_e176 >> bitcast<u32>(12i)) & 255u)], _e181);
    c_2 = _e182;
    let _e183 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e183))) == 0i) {
        let _e188 = c_2;
        param_5 = _e188.xyz;
        let _e190 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e190.x;
        c_2[1u] = _e190.y;
        c_2[2u] = _e190.z;
    }
    let _e197 = (*slot);
    if (lightmap_slot == (_e197 + 1i)) {
        let _e200 = c_2;
        param_6 = _e200.xyz;
        let _e202 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e202.x;
        c_2[1u] = _e202.y;
        c_2[2u] = _e202.z;
    }
    let _e209 = c_2;
    return _e209;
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
    var phi_797_: bool;

    let _e221 = (*lower);
    lo_1 = _e221.xyz;
    let _e223 = (*upper);
    hi_1 = _e223.xyz;
    let _e225 = (*ray);
    let _e228 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e225)) / max(abs(_e228), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e232 = lo_1;
    let _e233 = (*eye);
    let _e235 = inv;
    a = ((_e232 - _e233) * _e235);
    let _e237 = hi_1;
    let _e238 = (*eye);
    let _e240 = inv;
    b = ((_e237 - _e238) * _e240);
    let _e242 = a;
    let _e243 = b;
    nearT = min(_e242, _e243);
    let _e245 = a;
    let _e246 = b;
    farT = max(_e245, _e246);
    let _e249 = nearT[0u];
    let _e251 = nearT[1u];
    let _e253 = nearT[2u];
    enter = max(0f, max(_e249, max(_e251, _e253)));
    let _e258 = farT[0u];
    let _e260 = farT[1u];
    let _e262 = farT[2u];
    leave = min(1f, min(_e258, min(_e260, _e262)));
    let _e266 = leave;
    let _e267 = enter;
    if (_e266 <= _e267) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e270 = (*lower)[3u];
    let _e272 = scale;
    p = floor((vec4(_e270) / _e272));
    let _e276 = (*upper)[3u];
    let _e278 = scale;
    q = floor((vec4(_e276) / _e278));
    let _e281 = p;
    let _e282 = p;
    p = ((_e281 - (floor((_e282 / vec4(64f))) * 64f)) / vec4(63f));
    let _e290 = q;
    let _e291 = q;
    q = ((_e290 - (floor((_e291 / vec4(64f))) * 64f)) / vec4(63f));
    let _e299 = hi_1;
    let _e300 = lo_1;
    extent = ((_e299 - _e300) + vec3<f32>(0f, 0f, 128f));
    let _e303 = lo_1;
    let _e304 = p;
    let _e306 = extent;
    lightA = (_e303 + (_e304.xyz * _e306));
    let _e309 = lo_1;
    let _e310 = q;
    let _e312 = extent;
    lightB = (_e309 + (_e310.xyz * _e312));
    let _e316 = hi_1[2u];
    let _e318 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e316 - _e318) * 0.4f)));
    let _e323 = (*ray);
    distanceToSurface = max(length(_e323), 0.0001f);
    let _e326 = (*ray);
    let _e327 = distanceToSurface;
    direction = (_e326 / vec3(_e327));
    let _e330 = leave;
    let _e331 = enter;
    strideT = ((_e330 - _e331) * 0.25f);
    let _e334 = distanceToSurface;
    let _e335 = strideT;
    let _e337 = (*extinction);
    stepStops = ((_e334 * _e335) * _e337);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e339 = lo_1;
    let _e340 = (*lamp);
    let _e343 = (*lamp)[3u];
    gridLo = max(_e339, (_e340.xyz - vec3(_e343)));
    let _e347 = hi_1;
    let _e348 = (*lamp);
    let _e351 = (*lamp)[3u];
    gridHi = min(_e347, (_e348.xyz + vec3(_e351)));
    let _e355 = gridHi;
    let _e356 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e355 - _e356), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e360 = i;
        if (_e360 < 4i) {
            let _e362 = (*eye);
            let _e363 = (*ray);
            let _e364 = enter;
            let _e365 = i;
            let _e368 = strideT;
            pos = (_e362 + (_e363 * (_e364 + ((f32(_e365) + 0.5f) * _e368))));
            let _e374 = hi_1[2u];
            let _e376 = pos[2u];
            height = max((_e374 - _e376), 0f);
            let _e379 = pos;
            fold = sin(dot(_e379, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e382 = fold;
            let _e383 = pos;
            let _e385 = fold;
            strata = (_e382 * sin((dot(_e383, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e385)));
            let _e389 = height;
            let _e390 = strata;
            layer = max(0f, (_e389 * (1f + (0.32f * _e390))));
            let _e395 = edge;
            let _e396 = layer;
            let _e398 = height;
            let _e404 = strata;
            density = ((smoothstep(0f, _e395, _e396) * (0.78f + (0.42f * min((_e398 / 64f), 1f)))) * (1f + (0.22f * _e404)));
            let _e408 = transmission;
            let _e409 = stepStops;
            let _e411 = density;
            nextT = (_e408 * exp2((-(_e409) * _e411)));
            let _e415 = lightA;
            let _e416 = pos;
            da = (_e415 - _e416);
            let _e418 = lightB;
            let _e419 = pos;
            db = (_e418 - _e419);
            let _e421 = da;
            let _e422 = da;
            fallA = (16384f / (16384f + dot(_e421, _e422)));
            let _e426 = db;
            let _e427 = db;
            fallB = (16384f / (16384f + dot(_e426, _e427)));
            let _e432 = p[3u];
            let _e433 = fallA;
            let _e435 = direction;
            let _e436 = da;
            let _e439 = fallA;
            let _e446 = q[3u];
            let _e447 = fallB;
            let _e449 = direction;
            let _e450 = db;
            let _e453 = fallB;
            direct = (((_e432 * _e433) * (1f + (((0.65f * dot(_e435, _e436)) * sqrt(_e439)) / 128f))) + ((_e446 * _e447) * (1f + (((0.65f * dot(_e449, _e450)) * sqrt(_e453)) / 128f))));
            let _e461 = p[3u];
            let _e463 = q[3u];
            let _e467 = direct;
            source = ((1f - (0.12f * max(_e461, _e463))) + (1.1f * _e467));
            let _e470 = transmission;
            let _e471 = nextT;
            let _e473 = source;
            let _e475 = scatter;
            scatter = (_e475 + ((_e470 - _e471) * _e473));
            let _e477 = (*lamp);
            let _e479 = pos;
            toLamp = (_e477.xyz - _e479);
            let _e481 = toLamp;
            let _e482 = toLamp;
            d2_ = dot(_e481, _e482);
            let _e485 = (*lamp)[3u];
            let _e486 = (_e485 > 0f);
            phi_797_ = _e486;
            if _e486 {
                let _e487 = d2_;
                let _e489 = (*lamp)[3u];
                let _e491 = (*lamp)[3u];
                phi_797_ = (_e487 < (_e489 * _e491));
            }
            let _e495 = phi_797_;
            if _e495 {
                let _e496 = pos;
                let _e497 = gridLo;
                let _e499 = gridScale;
                uv_1 = clamp((((_e496 - _e497) * _e499) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e503 = uv_1;
                cell = min(floor(_e503), vec3<f32>(6f, 6f, 1f));
                let _e506 = uv_1;
                let _e507 = cell;
                w = (_e506 - _e507);
                let _e510 = cell[0u];
                x = i32(_e510);
                let _e512 = x;
                if (_e512 < 4i) {
                    let _e514 = x;
                    let _e517 = (*maskA)[(_e514 & 3i)];
                    local = _e517;
                } else {
                    let _e518 = x;
                    let _e521 = (*maskB)[(_e518 & 3i)];
                    local = _e521;
                }
                let _e522 = local;
                a0_ = _e522;
                let _e523 = x;
                if (_e523 < 3i) {
                    let _e525 = x;
                    let _e529 = (*maskA)[((_e525 + 1i) & 3i)];
                    local_1 = _e529;
                } else {
                    let _e530 = x;
                    let _e534 = (*maskB)[((_e530 + 1i) & 3i)];
                    local_1 = _e534;
                }
                let _e535 = local_1;
                a1_ = _e535;
                let _e536 = a0_;
                let _e537 = a1_;
                let _e538 = a0_;
                let _e539 = a1_;
                let _e542 = cell[1u];
                let _e545 = cell[2u];
                packedBits = ((vec4<f32>(_e536, _e537, _e538, _e539) * exp2((-(_e542) - (8f * _e545)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e551 = packedBits;
                bits = floor(_e551);
                let _e553 = bits;
                shifted = floor((_e553 * 0.5f));
                let _e556 = bits;
                let _e557 = shifted;
                let _e560 = shifted;
                let _e561 = shifted;
                let _e567 = w[1u];
                vis = mix((_e556 - (_e557 * 2f)), (_e560 - (floor((_e561 * 0.5f)) * 2f)), vec4(_e567));
                let _e570 = vis;
                let _e572 = vis;
                let _e575 = w[0u];
                slices = mix(_e570.xz, _e572.yw, vec2(_e575));
                let _e579 = slices[0u];
                let _e581 = slices[1u];
                let _e583 = w[2u];
                visibility = mix(_e579, _e581, _e583);
                let _e585 = d2_;
                let _e587 = (*lamp)[3u];
                let _e589 = (*lamp)[3u];
                radial = (1f - (_e585 / (_e587 * _e589)));
                let _e593 = direction;
                let _e594 = toLamp;
                let _e596 = d2_;
                mu = (dot(_e593, _e594) / sqrt((_e596 + 64f)));
                let _e600 = mu;
                denom = (1.2025f - (0.9f * _e600));
                let _e603 = denom;
                let _e604 = denom;
                phase = (0.7975f / (_e603 * sqrt(_e604)));
                let _e608 = transmission;
                let _e609 = nextT;
                let _e611 = visibility;
                let _e613 = radial;
                let _e615 = radial;
                let _e617 = phase;
                let _e619 = shaft;
                shaft = (_e619 + (((((_e608 - _e609) * _e611) * _e613) * _e615) * _e617));
            }
            let _e621 = nextT;
            transmission = _e621;
            continue;
        } else {
            break;
        }
        continuing {
            let _e622 = i;
            i = (_e622 + 1i);
        }
    }
    let _e624 = transmission;
    let _e625 = scatter;
    let _e626 = shaft;
    return vec3<f32>(_e624, _e625, _e626);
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
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: vec3<f32>;
    var param_24: vec2<f32>;
    var param_25: f32;
    var fogAmount: f32;
    var param_26: f32;
    var param_27: vec4<f32>;
    var phi_1253_: bool;
    var phi_1328_: bool;

    let _e193 = unnamed.fogEyeT[3u];
    if (_e193 > 0f) {
        let _e195 = fog_tex_coord_1;
        let _e197 = unnamed.fogEyeT;
        let _e201 = unnamed.fogEyeT;
        param_7 = _e201.xyz;
        param_8 = (_e195 - _e197.xyz);
        let _e204 = unnamed.fogDistanceVector;
        param_9 = _e204;
        let _e206 = unnamed.fogDepthVector;
        param_10 = _e206;
        let _e209 = unnamed.fogEyeT[3u];
        param_11 = _e209;
        let _e211 = unnamed.fogLamp;
        param_12 = _e211;
        let _e213 = unnamed.fogMaskA;
        param_13 = _e213;
        let _e215 = unnamed.fogMaskB;
        param_14 = _e215;
        let _e216 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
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
    param_15 = _e266.xyz;
    let _e268 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e270 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e268.x, _e268.y, _e268.z, _e270);
    param_16 = 0u;
    let _e275 = frag_tex_coord0_1;
    param_17 = _e275;
    param_18 = 0i;
    let _e276 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e276;
    param_19 = 1u;
    let _e277 = frag_tex_coord1_1;
    param_20 = _e277;
    param_21 = 1i;
    let _e278 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor1_ = _e278;
    let _e279 = sampledColor0_;
    let _e280 = frag_color0_;
    color0_ = (_e279 * _e280);
    if override_type_3_ {
        let _e282 = sampledColor1_;
        color1_ = _e282;
        let _e283 = color0_;
        let _e285 = color1_;
        let _e287 = (_e283.xyz + _e285.xyz);
        let _e289 = color0_[3u];
        let _e291 = color1_[3u];
        base = vec4<f32>(_e287.x, _e287.y, _e287.z, (_e289 * _e291));
    } else {
        if override_type_3_1 {
            let _e297 = sampledColor1_;
            let _e298 = frag_color0_;
            color1_1 = (_e297 * _e298);
            let _e300 = color0_;
            let _e302 = color1_1;
            let _e304 = (_e300.xyz + _e302.xyz);
            let _e306 = color0_[3u];
            let _e308 = color1_1[3u];
            base = vec4<f32>(_e304.x, _e304.y, _e304.z, (_e306 * _e308));
        } else {
            let _e314 = sampledColor1_;
            color1_2 = _e314;
            let _e315 = color0_;
            let _e317 = color1_2;
            let _e319 = (_e315.xyz * _e317.xyz);
            base[0u] = _e319.x;
            base[1u] = _e319.y;
            base[2u] = _e319.z;
            let _e327 = color0_[3u];
            let _e329 = color1_2[3u];
            base[3u] = (_e327 * _e329);
        }
    }
    phi_1253_ = override_type_3_2;
    if override_type_3_2 {
        let _e333 = unnamed.worldLightParams;
        phi_1253_ = any((_e333.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e338 = phi_1253_;
    if _e338 {
        let _e341 = unnamed.worldLightParams[1u];
        wetness = clamp(_e341, 0f, 1f);
        let _e345 = unnamed.worldLightParams[2u];
        frost = clamp(_e345, 0f, 1f);
        let _e347 = base;
        luminance = dot(_e347.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e350 = wetness;
        let _e352 = base;
        let _e354 = (_e352.xyz * mix(1f, 0.82f, _e350));
        base[0u] = _e354.x;
        base[1u] = _e354.y;
        base[2u] = _e354.z;
        let _e361 = base;
        let _e363 = luminance;
        let _e365 = luminance;
        let _e367 = luminance;
        let _e369 = frost;
        let _e372 = mix(_e361.xyz, vec3<f32>((_e363 * 0.88f), (_e365 * 0.94f), _e367), vec3((_e369 * 0.55f)));
        base[0u] = _e372.x;
        base[1u] = _e372.y;
        base[2u] = _e372.z;
    }
    let _e381 = unnamed.materialFactors[0u];
    if (_e381 >= 0f) {
        let _e384 = unnamed.materialBaseColor;
        let _e385 = base;
        base = (_e385 * _e384);
    }
    let _e390 = unnamed.packed_indices[2i][3u];
    let _e392 = ((_e390 != 0u) && override_type_3_3);
    phi_1328_ = _e392;
    if _e392 {
        let _e393 = textureDimensions(gtaoMap, 0i);
        phi_1328_ = (vec2<i32>(_e393).x > 8i);
    }
    let _e398 = phi_1328_;
    if _e398 {
        let _e399 = sampledColor0_;
        tint_1 = _e399.xyz;
        if override_type_3_4 {
            let _e401 = sampledColor1_;
            tint_1 = _e401.xyz;
        }
        let _e403 = sampledColor0_;
        baked_1 = _e403.xyz;
        if override_type_3_5 {
            let _e405 = sampledColor1_;
            baked_1 = _e405.xyz;
        }
        let _e407 = gl_FragCoord_1;
        let _e410 = textureLoad(gtaoMap, vec2<i32>(_e407.xy), 0i);
        let _e411 = tint_1;
        param_22 = _e411;
        let _e412 = baked_1;
        param_23 = _e412;
        param_24 = _e410.xy;
        let _e415 = gl_FragCoord_1[3u];
        param_25 = _e415;
        let _e416 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_22), (&param_23), (&param_24), (&param_25));
        let _e417 = base;
        let _e419 = (_e417.xyz * _e416);
        base[0u] = _e419.x;
        base[1u] = _e419.y;
        base[2u] = _e419.z;
    }
    let _e426 = color0_;
    let _e429 = unnamed.emissionRadiance;
    let _e432 = base;
    let _e434 = (_e432.xyz + (_e426.xyz * _e429.xyz));
    base[0u] = _e434.x;
    base[1u] = _e434.y;
    base[2u] = _e434.z;
    let _e441 = wired_advanced_fog_enabled_u0028_();
    if _e441 {
        let _e442 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e442;
        if override_type_3_6 {
            let _e443 = fogAmount;
            let _e445 = base;
            let _e447 = (_e445.xyz * (1f - _e443));
            base[0u] = _e447.x;
            base[1u] = _e447.y;
            base[2u] = _e447.z;
        } else {
            if override_type_3_7 {
                let _e454 = fogAmount;
                let _e456 = base;
                base = (_e456 * (1f - _e454));
            } else {
                if override_type_3_8 {
                    let _e458 = fogAmount;
                    let _e461 = base[3u];
                    base[3u] = (_e461 * (1f - _e458));
                } else {
                    let _e464 = base;
                    let _e467 = unnamed.advancedFogColorDensity;
                    let _e469 = fogAmount;
                    let _e471 = mix(_e464.xyz, _e467.xyz, vec3(_e469));
                    base[0u] = _e471.x;
                    base[1u] = _e471.y;
                    base[2u] = _e471.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e478 = base;
            let _e481 = fog[3u];
            let _e483 = (_e478.xyz * (1f - _e481));
            base[0u] = _e483.x;
            base[1u] = _e483.y;
            base[2u] = _e483.z;
        } else {
            if override_type_3_10 {
                let _e490 = base;
                let _e492 = fog[3u];
                base = (_e490 * (1f - _e492));
            } else {
                if override_type_3_11 {
                    let _e496 = base[3u];
                    let _e498 = fog[3u];
                    base[3u] = (_e496 * (1f - _e498));
                } else {
                    let _e502 = base;
                    let _e503 = fog;
                    let _e505 = fog[3u];
                    base = mix(_e502, _e503, vec4(_e505));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e509 = base[3u];
        if (_e509 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e511 = base;
            let _e513 = base;
            if (dot(_e511.xyz, _e513.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e517 = base;
    out_color = _e517;
    param_26 = 1f;
    let _e518 = base;
    param_27 = _e518;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_26), (&param_27));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
