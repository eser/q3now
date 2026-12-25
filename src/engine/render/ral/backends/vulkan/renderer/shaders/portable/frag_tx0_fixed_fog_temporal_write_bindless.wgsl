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
override override_type_3_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_3_1: bool = (alpha_test_func == 2i);
override override_type_3_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_3_3: bool = (alpha_test_func == 1i);
override override_type_3_4: bool = (alpha_test_func == 2i);
override override_type_3_5: bool = (alpha_test_func == 3i);
override override_type_3_6: bool = (lightmap_slot != 0i);
override override_type_3_7: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
override override_type_3_11: bool = (acff == 1i);
override override_type_3_12: bool = (acff == 2i);
override override_type_3_13: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_14: bool = (discard_mode == 1i);
override override_type_3_15: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_101_: bool;

    let _e157 = (*value);
    let _e158 = (*value);
    let _e160 = all((_e157 == _e158));
    phi_101_ = _e160;
    if _e160 {
        let _e161 = (*value);
        phi_101_ = all((abs(_e161) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e166 = phi_101_;
    return _e166;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_86_: bool;

    let _e157 = (*value_1);
    let _e158 = (*value_1);
    let _e160 = all((_e157 == _e158));
    phi_86_ = _e160;
    if _e160 {
        let _e161 = (*value_1);
        phi_86_ = all((abs(_e161) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e166 = phi_86_;
    return _e166;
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
    var phi_125_: bool;
    var phi_134_: bool;
    var phi_144_: bool;
    var phi_151_: bool;
    var phi_180_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e168 = temporalOutcome_1;
    let _e169 = (_e168 != 1u);
    phi_125_ = _e169;
    if !(_e169) {
        let _e171 = temporalCurrentClip_1;
        param = _e171;
        let _e172 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_125_ = !(_e172);
    }
    let _e175 = phi_125_;
    phi_134_ = _e175;
    if !(_e175) {
        let _e177 = temporalPreviousClip_1;
        param_1 = _e177;
        let _e178 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_134_ = !(_e178);
    }
    let _e181 = phi_134_;
    phi_144_ = _e181;
    if !(_e181) {
        let _e184 = temporalCurrentClip_1[3u];
        phi_144_ = (_e184 <= 0.000001f);
    }
    let _e187 = phi_144_;
    phi_151_ = _e187;
    if !(_e187) {
        let _e190 = temporalPreviousClip_1[3u];
        phi_151_ = (_e190 <= 0.000001f);
    }
    let _e193 = phi_151_;
    if _e193 {
        return;
    }
    let _e194 = temporalCurrentClip_1;
    let _e197 = temporalCurrentClip_1[3u];
    currentNdc = (_e194.xy / vec2(_e197));
    let _e200 = temporalPreviousClip_1;
    let _e203 = temporalPreviousClip_1[3u];
    previousNdc = (_e200.xy / vec2(_e203));
    let _e206 = currentNdc;
    param_2 = _e206;
    let _e207 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e208 = !(_e207);
    phi_180_ = _e208;
    if !(_e208) {
        let _e210 = previousNdc;
        param_3 = _e210;
        let _e211 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_180_ = !(_e211);
    }
    let _e214 = phi_180_;
    if _e214 {
        return;
    }
    let _e215 = currentNdc;
    currentUv = ((_e215 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e218 = previousNdc;
    previousUv = ((_e218 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e221 = currentUv;
    let _e222 = previousUv;
    velocity = (_e221 - _e222);
    let _e224 = velocity;
    param_4 = _e224;
    let _e225 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e225) {
        return;
    }
    let _e227 = velocity;
    out_temporal_velocity = _e227;
    let _e228 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e228, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_3_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e161 = (*alpha);
        let _e164 = span;
        return clamp((abs((_e161 - alpha_test_value)) / _e164), 0f, 1f);
    } else {
        if override_type_3_1 {
            let _e167 = (*alpha);
            return clamp(((alpha_test_value - _e167) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_3_2 {
                let _e172 = (*alpha);
                return clamp(((_e172 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e159 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e159 + 0.5f));
    let _e164 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e166 = fogType;
    let _e169 = fogType;
    return (((_e164 > 0.5f) && (_e166 >= 1i)) && (_e169 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e159 = wired_advanced_fog_enabled_u0028_();
    if !(_e159) {
        return 0f;
    }
    let _e162 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e162, 0.000001f));
    let _e167 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e167 + 0.5f));
    let _e170 = fogType_1;
    if (_e170 == 1i) {
        let _e174 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e174 <= 0f) {
            return 0f;
        }
        let _e176 = viewDepth;
        let _e179 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e176 / _e179), 0f, 1f);
    }
    let _e184 = unnamed.advancedFogColorDensity[3u];
    let _e186 = viewDepth;
    opticalDepth = (max(_e184, 0f) * _e186);
    let _e188 = fogType_1;
    if (_e188 == 2i) {
        let _e190 = opticalDepth;
        return clamp((1f - exp(-(_e190))), 0f, 1f);
    }
    let _e195 = opticalDepth;
    let _e196 = opticalDepth;
    return clamp((1f - exp(-((_e195 * _e196)))), 0f, 1f);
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

    let _e169 = (*hist)[1u];
    let _e170 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e169 * _e170) - 1f))));
    let _e177 = (*hist)[0u];
    raw = clamp(_e177, 0f, 1f);
    let _e179 = raw;
    let _e180 = raw;
    let _e184 = confidence;
    v = mix(1f, (_e179 * (0.35f + (0.65f * _e180))), _e184);
    let _e186 = (*tint);
    c = clamp(_e186, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e188 = c;
    let _e191 = v;
    let _e193 = c;
    let _e197 = v;
    let _e199 = c;
    let _e203 = v;
    bounce = (((((((((_e188 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e191) - (_e193 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e197) + (_e199 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e203);
    let _e205 = (*baked);
    light = dot(_e205, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e207 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e207)));
    let _e211 = weight;
    let _e213 = v;
    let _e215 = v;
    gain = (1f - (((0.72f * _e211) * _e213) * (1f - _e215)));
    let _e219 = gain;
    let _e220 = bounce;
    let _e221 = v;
    let _e224 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e220, vec3(_e221), vec3<f32>(1f, 1f, 1f)), vec3(_e224)) * _e219);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e159 = (*rgb);
    let _e162 = unnamed.worldLightParams[0u];
    boosted = (_e159 * _e162);
    let _e165 = boosted[0u];
    let _e167 = boosted[1u];
    let _e169 = boosted[2u];
    peak = max(_e165, max(_e167, _e169));
    let _e172 = peak;
    if (_e172 > 1f) {
        let _e174 = peak;
        let _e175 = boosted;
        boosted = (_e175 / vec3(_e174));
    }
    let _e178 = boosted;
    return _e178;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e160 = (*c_1);
    (*c_1) = max(_e160, vec3<f32>(0f, 0f, 0f));
    let _e162 = (*c_1);
    cutoff = (_e162 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e164 = (*c_1);
    lo = (_e164 / vec3(12.92f));
    let _e167 = (*c_1);
    hi = pow(((_e167 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e172 = hi;
    let _e173 = lo;
    let _e174 = cutoff;
    return mix(_e172, _e173, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e174));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e162 = (*role);
    let _e164 = (*role);
    let _e169 = unnamed.packed_indices[(_e162 / 4u)][(_e164 % 4u)];
    let _e172 = (*role);
    let _e174 = (*role);
    let _e179 = unnamed.packed_indices[(_e172 / 4u)][(_e174 % 4u)];
    let _e184 = (*uv);
    let _e185 = textureSample(wired_bindless_images[(_e169 & 4095u)], wired_bindless_samplers[((_e179 >> bitcast<u32>(12i)) & 255u)], _e184);
    c_2 = _e185;
    let _e186 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e186))) == 0i) {
        let _e191 = c_2;
        param_5 = _e191.xyz;
        let _e193 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e193.x;
        c_2[1u] = _e193.y;
        c_2[2u] = _e193.z;
    }
    let _e200 = (*slot);
    if (lightmap_slot == (_e200 + 1i)) {
        let _e203 = c_2;
        param_6 = _e203.xyz;
        let _e205 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e205.x;
        c_2[1u] = _e205.y;
        c_2[2u] = _e205.z;
    }
    let _e212 = c_2;
    return _e212;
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
    var phi_840_: bool;

    let _e224 = (*lower);
    lo_1 = _e224.xyz;
    let _e226 = (*upper);
    hi_1 = _e226.xyz;
    let _e228 = (*ray);
    let _e231 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e228)) / max(abs(_e231), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e235 = lo_1;
    let _e236 = (*eye);
    let _e238 = inv;
    a = ((_e235 - _e236) * _e238);
    let _e240 = hi_1;
    let _e241 = (*eye);
    let _e243 = inv;
    b = ((_e240 - _e241) * _e243);
    let _e245 = a;
    let _e246 = b;
    nearT = min(_e245, _e246);
    let _e248 = a;
    let _e249 = b;
    farT = max(_e248, _e249);
    let _e252 = nearT[0u];
    let _e254 = nearT[1u];
    let _e256 = nearT[2u];
    enter = max(0f, max(_e252, max(_e254, _e256)));
    let _e261 = farT[0u];
    let _e263 = farT[1u];
    let _e265 = farT[2u];
    leave = min(1f, min(_e261, min(_e263, _e265)));
    let _e269 = leave;
    let _e270 = enter;
    if (_e269 <= _e270) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e273 = (*lower)[3u];
    let _e275 = scale;
    p = floor((vec4(_e273) / _e275));
    let _e279 = (*upper)[3u];
    let _e281 = scale;
    q = floor((vec4(_e279) / _e281));
    let _e284 = p;
    let _e285 = p;
    p = ((_e284 - (floor((_e285 / vec4(64f))) * 64f)) / vec4(63f));
    let _e293 = q;
    let _e294 = q;
    q = ((_e293 - (floor((_e294 / vec4(64f))) * 64f)) / vec4(63f));
    let _e302 = hi_1;
    let _e303 = lo_1;
    extent = ((_e302 - _e303) + vec3<f32>(0f, 0f, 128f));
    let _e306 = lo_1;
    let _e307 = p;
    let _e309 = extent;
    lightA = (_e306 + (_e307.xyz * _e309));
    let _e312 = lo_1;
    let _e313 = q;
    let _e315 = extent;
    lightB = (_e312 + (_e313.xyz * _e315));
    let _e319 = hi_1[2u];
    let _e321 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e319 - _e321) * 0.4f)));
    let _e326 = (*ray);
    distanceToSurface = max(length(_e326), 0.0001f);
    let _e329 = (*ray);
    let _e330 = distanceToSurface;
    direction = (_e329 / vec3(_e330));
    let _e333 = leave;
    let _e334 = enter;
    strideT = ((_e333 - _e334) * 0.25f);
    let _e337 = distanceToSurface;
    let _e338 = strideT;
    let _e340 = (*extinction);
    stepStops = ((_e337 * _e338) * _e340);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e342 = lo_1;
    let _e343 = (*lamp);
    let _e346 = (*lamp)[3u];
    gridLo = max(_e342, (_e343.xyz - vec3(_e346)));
    let _e350 = hi_1;
    let _e351 = (*lamp);
    let _e354 = (*lamp)[3u];
    gridHi = min(_e350, (_e351.xyz + vec3(_e354)));
    let _e358 = gridHi;
    let _e359 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e358 - _e359), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e363 = i;
        if (_e363 < 4i) {
            let _e365 = (*eye);
            let _e366 = (*ray);
            let _e367 = enter;
            let _e368 = i;
            let _e371 = strideT;
            pos = (_e365 + (_e366 * (_e367 + ((f32(_e368) + 0.5f) * _e371))));
            let _e377 = hi_1[2u];
            let _e379 = pos[2u];
            height = max((_e377 - _e379), 0f);
            let _e382 = pos;
            fold = sin(dot(_e382, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e385 = fold;
            let _e386 = pos;
            let _e388 = fold;
            strata = (_e385 * sin((dot(_e386, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e388)));
            let _e392 = height;
            let _e393 = strata;
            layer = max(0f, (_e392 * (1f + (0.32f * _e393))));
            let _e398 = edge;
            let _e399 = layer;
            let _e401 = height;
            let _e407 = strata;
            density = ((smoothstep(0f, _e398, _e399) * (0.78f + (0.42f * min((_e401 / 64f), 1f)))) * (1f + (0.22f * _e407)));
            let _e411 = transmission;
            let _e412 = stepStops;
            let _e414 = density;
            nextT = (_e411 * exp2((-(_e412) * _e414)));
            let _e418 = lightA;
            let _e419 = pos;
            da = (_e418 - _e419);
            let _e421 = lightB;
            let _e422 = pos;
            db = (_e421 - _e422);
            let _e424 = da;
            let _e425 = da;
            fallA = (16384f / (16384f + dot(_e424, _e425)));
            let _e429 = db;
            let _e430 = db;
            fallB = (16384f / (16384f + dot(_e429, _e430)));
            let _e435 = p[3u];
            let _e436 = fallA;
            let _e438 = direction;
            let _e439 = da;
            let _e442 = fallA;
            let _e449 = q[3u];
            let _e450 = fallB;
            let _e452 = direction;
            let _e453 = db;
            let _e456 = fallB;
            direct = (((_e435 * _e436) * (1f + (((0.65f * dot(_e438, _e439)) * sqrt(_e442)) / 128f))) + ((_e449 * _e450) * (1f + (((0.65f * dot(_e452, _e453)) * sqrt(_e456)) / 128f))));
            let _e464 = p[3u];
            let _e466 = q[3u];
            let _e470 = direct;
            source = ((1f - (0.12f * max(_e464, _e466))) + (1.1f * _e470));
            let _e473 = transmission;
            let _e474 = nextT;
            let _e476 = source;
            let _e478 = scatter;
            scatter = (_e478 + ((_e473 - _e474) * _e476));
            let _e480 = (*lamp);
            let _e482 = pos;
            toLamp = (_e480.xyz - _e482);
            let _e484 = toLamp;
            let _e485 = toLamp;
            d2_ = dot(_e484, _e485);
            let _e488 = (*lamp)[3u];
            let _e489 = (_e488 > 0f);
            phi_840_ = _e489;
            if _e489 {
                let _e490 = d2_;
                let _e492 = (*lamp)[3u];
                let _e494 = (*lamp)[3u];
                phi_840_ = (_e490 < (_e492 * _e494));
            }
            let _e498 = phi_840_;
            if _e498 {
                let _e499 = pos;
                let _e500 = gridLo;
                let _e502 = gridScale;
                uv_1 = clamp((((_e499 - _e500) * _e502) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e506 = uv_1;
                cell = min(floor(_e506), vec3<f32>(6f, 6f, 1f));
                let _e509 = uv_1;
                let _e510 = cell;
                w = (_e509 - _e510);
                let _e513 = cell[0u];
                x = i32(_e513);
                let _e515 = x;
                if (_e515 < 4i) {
                    let _e517 = x;
                    let _e520 = (*maskA)[(_e517 & 3i)];
                    local = _e520;
                } else {
                    let _e521 = x;
                    let _e524 = (*maskB)[(_e521 & 3i)];
                    local = _e524;
                }
                let _e525 = local;
                a0_ = _e525;
                let _e526 = x;
                if (_e526 < 3i) {
                    let _e528 = x;
                    let _e532 = (*maskA)[((_e528 + 1i) & 3i)];
                    local_1 = _e532;
                } else {
                    let _e533 = x;
                    let _e537 = (*maskB)[((_e533 + 1i) & 3i)];
                    local_1 = _e537;
                }
                let _e538 = local_1;
                a1_ = _e538;
                let _e539 = a0_;
                let _e540 = a1_;
                let _e541 = a0_;
                let _e542 = a1_;
                let _e545 = cell[1u];
                let _e548 = cell[2u];
                packedBits = ((vec4<f32>(_e539, _e540, _e541, _e542) * exp2((-(_e545) - (8f * _e548)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e554 = packedBits;
                bits = floor(_e554);
                let _e556 = bits;
                shifted = floor((_e556 * 0.5f));
                let _e559 = bits;
                let _e560 = shifted;
                let _e563 = shifted;
                let _e564 = shifted;
                let _e570 = w[1u];
                vis = mix((_e559 - (_e560 * 2f)), (_e563 - (floor((_e564 * 0.5f)) * 2f)), vec4(_e570));
                let _e573 = vis;
                let _e575 = vis;
                let _e578 = w[0u];
                slices = mix(_e573.xz, _e575.yw, vec2(_e578));
                let _e582 = slices[0u];
                let _e584 = slices[1u];
                let _e586 = w[2u];
                visibility = mix(_e582, _e584, _e586);
                let _e588 = d2_;
                let _e590 = (*lamp)[3u];
                let _e592 = (*lamp)[3u];
                radial = (1f - (_e588 / (_e590 * _e592)));
                let _e596 = direction;
                let _e597 = toLamp;
                let _e599 = d2_;
                mu = (dot(_e596, _e597) / sqrt((_e599 + 64f)));
                let _e603 = mu;
                denom = (1.2025f - (0.9f * _e603));
                let _e606 = denom;
                let _e607 = denom;
                phase = (0.7975f / (_e606 * sqrt(_e607)));
                let _e611 = transmission;
                let _e612 = nextT;
                let _e614 = visibility;
                let _e616 = radial;
                let _e618 = radial;
                let _e620 = phase;
                let _e622 = shaft;
                shaft = (_e622 + (((((_e611 - _e612) * _e614) * _e616) * _e618) * _e620));
            }
            let _e624 = nextT;
            transmission = _e624;
            continue;
        } else {
            break;
        }
        continuing {
            let _e625 = i;
            i = (_e625 + 1i);
        }
    }
    let _e627 = transmission;
    let _e628 = scatter;
    let _e629 = shaft;
    return vec3<f32>(_e627, _e628, _e629);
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
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_18: vec3<f32>;
    var param_19: vec3<f32>;
    var param_20: vec2<f32>;
    var param_21: f32;
    var fogAmount: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: vec4<f32>;
    var phi_1253_: bool;
    var phi_1328_: bool;

    let _e189 = unnamed.fogEyeT[3u];
    if (_e189 > 0f) {
        let _e191 = fog_tex_coord_1;
        let _e193 = unnamed.fogEyeT;
        let _e197 = unnamed.fogEyeT;
        param_7 = _e197.xyz;
        param_8 = (_e191 - _e193.xyz);
        let _e200 = unnamed.fogDistanceVector;
        param_9 = _e200;
        let _e202 = unnamed.fogDepthVector;
        param_10 = _e202;
        let _e205 = unnamed.fogEyeT[3u];
        param_11 = _e205;
        let _e207 = unnamed.fogLamp;
        param_12 = _e207;
        let _e209 = unnamed.fogMaskA;
        param_13 = _e209;
        let _e211 = unnamed.fogMaskB;
        param_14 = _e211;
        let _e212 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e212;
        let _e214 = transfer[0u];
        opacity = (1f - _e214);
        let _e217 = unnamed.fogColor;
        let _e220 = transfer[1u];
        let _e223 = unnamed.fogRgb;
        let _e226 = transfer[2u];
        let _e229 = opacity;
        let _e232 = (((_e217.xyz * _e220) + (_e223.xyz * _e226)) / vec3(max(_e229, 0.000001f)));
        let _e233 = opacity;
        let _e236 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e232.x, _e232.y, _e232.z, (_e233 * _e236));
    } else {
        let _e245 = unnamed.packed_indices[0i][3u];
        let _e251 = unnamed.packed_indices[0i][3u];
        let _e256 = fog_tex_coord_1;
        let _e258 = textureSample(wired_bindless_images[(_e245 & 4095u)], wired_bindless_samplers[((_e251 >> bitcast<u32>(12i)) & 255u)], _e256.xy);
        let _e260 = unnamed.fogColor;
        fog = (_e258 * _e260);
    }
    param_15 = 0u;
    let _e262 = frag_tex_coord0_1;
    param_16 = _e262;
    param_17 = 0i;
    let _e263 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e263;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e268 = sampledColor0_;
    let _e269 = frag_color;
    color0_ = (_e268 * _e269);
    let _e271 = color0_;
    base = _e271;
    if override_type_3_3 {
        let _e273 = color0_[3u];
        if (_e273 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e276 = color0_[3u];
            if (_e276 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_5 {
                let _e279 = color0_[3u];
                if (_e279 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e281 = color0_;
    base = _e281;
    phi_1253_ = override_type_3_6;
    if override_type_3_6 {
        let _e283 = unnamed.worldLightParams;
        phi_1253_ = any((_e283.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e288 = phi_1253_;
    if _e288 {
        let _e291 = unnamed.worldLightParams[1u];
        wetness = clamp(_e291, 0f, 1f);
        let _e295 = unnamed.worldLightParams[2u];
        frost = clamp(_e295, 0f, 1f);
        let _e297 = base;
        luminance = dot(_e297.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e300 = wetness;
        let _e302 = base;
        let _e304 = (_e302.xyz * mix(1f, 0.82f, _e300));
        base[0u] = _e304.x;
        base[1u] = _e304.y;
        base[2u] = _e304.z;
        let _e311 = base;
        let _e313 = luminance;
        let _e315 = luminance;
        let _e317 = luminance;
        let _e319 = frost;
        let _e322 = mix(_e311.xyz, vec3<f32>((_e313 * 0.88f), (_e315 * 0.94f), _e317), vec3((_e319 * 0.55f)));
        base[0u] = _e322.x;
        base[1u] = _e322.y;
        base[2u] = _e322.z;
    }
    let _e331 = unnamed.materialFactors[0u];
    if (_e331 >= 0f) {
        let _e334 = unnamed.materialBaseColor;
        let _e335 = base;
        base = (_e335 * _e334);
    }
    let _e340 = unnamed.packed_indices[2i][3u];
    let _e342 = ((_e340 != 0u) && override_type_3_7);
    phi_1328_ = _e342;
    if _e342 {
        let _e343 = textureDimensions(gtaoMap, 0i);
        phi_1328_ = (vec2<i32>(_e343).x > 8i);
    }
    let _e348 = phi_1328_;
    if _e348 {
        let _e349 = sampledColor0_;
        tint_1 = _e349.xyz;
        let _e351 = sampledColor0_;
        baked_1 = _e351.xyz;
        let _e353 = gl_FragCoord_1;
        let _e356 = textureLoad(gtaoMap, vec2<i32>(_e353.xy), 0i);
        let _e357 = tint_1;
        param_18 = _e357;
        let _e358 = baked_1;
        param_19 = _e358;
        param_20 = _e356.xy;
        let _e361 = gl_FragCoord_1[3u];
        param_21 = _e361;
        let _e362 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_18), (&param_19), (&param_20), (&param_21));
        let _e363 = base;
        let _e365 = (_e363.xyz * _e362);
        base[0u] = _e365.x;
        base[1u] = _e365.y;
        base[2u] = _e365.z;
    }
    let _e372 = color0_;
    let _e375 = unnamed.emissionRadiance;
    let _e378 = base;
    let _e380 = (_e378.xyz + (_e372.xyz * _e375.xyz));
    base[0u] = _e380.x;
    base[1u] = _e380.y;
    base[2u] = _e380.z;
    let _e387 = wired_advanced_fog_enabled_u0028_();
    if _e387 {
        let _e388 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e388;
        if override_type_3_8 {
            let _e389 = fogAmount;
            let _e391 = base;
            let _e393 = (_e391.xyz * (1f - _e389));
            base[0u] = _e393.x;
            base[1u] = _e393.y;
            base[2u] = _e393.z;
        } else {
            if override_type_3_9 {
                let _e400 = fogAmount;
                let _e402 = base;
                base = (_e402 * (1f - _e400));
            } else {
                if override_type_3_10 {
                    let _e404 = fogAmount;
                    let _e407 = base[3u];
                    base[3u] = (_e407 * (1f - _e404));
                } else {
                    let _e410 = base;
                    let _e413 = unnamed.advancedFogColorDensity;
                    let _e415 = fogAmount;
                    let _e417 = mix(_e410.xyz, _e413.xyz, vec3(_e415));
                    base[0u] = _e417.x;
                    base[1u] = _e417.y;
                    base[2u] = _e417.z;
                }
            }
        }
    } else {
        if override_type_3_11 {
            let _e424 = base;
            let _e427 = fog[3u];
            let _e429 = (_e424.xyz * (1f - _e427));
            base[0u] = _e429.x;
            base[1u] = _e429.y;
            base[2u] = _e429.z;
        } else {
            if override_type_3_12 {
                let _e436 = base;
                let _e438 = fog[3u];
                base = (_e436 * (1f - _e438));
            } else {
                if override_type_3_13 {
                    let _e442 = base[3u];
                    let _e444 = fog[3u];
                    base[3u] = (_e442 * (1f - _e444));
                } else {
                    let _e448 = base;
                    let _e449 = fog;
                    let _e451 = fog[3u];
                    base = mix(_e448, _e449, vec4(_e451));
                }
            }
        }
    }
    if override_type_3_14 {
        let _e455 = base[3u];
        if (_e455 == 0f) {
            discard;
        }
    } else {
        if override_type_3_15 {
            let _e457 = base;
            let _e459 = base;
            if (dot(_e457.xyz, _e459.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e463 = base;
    out_color = _e463;
    let _e465 = color0_[3u];
    param_22 = _e465;
    let _e466 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_22));
    param_23 = _e466;
    let _e467 = base;
    param_24 = _e467;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_23), (&param_24));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
