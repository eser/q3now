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
override override_type_3_6: bool = (lightmap_slot == 3i);
@id(10) override acff: i32 = 0i;
override override_type_3_7: bool = (acff == 1i);
override override_type_3_8: bool = (acff == 2i);
override override_type_3_9: bool = (acff == 3i);
override override_type_3_10: bool = (acff == 1i);
override override_type_3_11: bool = (acff == 2i);
override override_type_3_12: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_13: bool = (discard_mode == 1i);
override override_type_3_14: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_97_: bool;

    let _e156 = (*value);
    let _e157 = (*value);
    let _e159 = all((_e156 == _e157));
    phi_97_ = _e159;
    if _e159 {
        let _e160 = (*value);
        phi_97_ = all((abs(_e160) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e165 = phi_97_;
    return _e165;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_82_: bool;

    let _e156 = (*value_1);
    let _e157 = (*value_1);
    let _e159 = all((_e156 == _e157));
    phi_82_ = _e159;
    if _e159 {
        let _e160 = (*value_1);
        phi_82_ = all((abs(_e160) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e165 = phi_82_;
    return _e165;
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
    let _e167 = temporalOutcome_1;
    let _e168 = (_e167 != 1u);
    phi_121_ = _e168;
    if !(_e168) {
        let _e170 = temporalCurrentClip_1;
        param = _e170;
        let _e171 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_121_ = !(_e171);
    }
    let _e174 = phi_121_;
    phi_130_ = _e174;
    if !(_e174) {
        let _e176 = temporalPreviousClip_1;
        param_1 = _e176;
        let _e177 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_130_ = !(_e177);
    }
    let _e180 = phi_130_;
    phi_140_ = _e180;
    if !(_e180) {
        let _e183 = temporalCurrentClip_1[3u];
        phi_140_ = (_e183 <= 0.000001f);
    }
    let _e186 = phi_140_;
    phi_147_ = _e186;
    if !(_e186) {
        let _e189 = temporalPreviousClip_1[3u];
        phi_147_ = (_e189 <= 0.000001f);
    }
    let _e192 = phi_147_;
    if _e192 {
        return;
    }
    let _e193 = temporalCurrentClip_1;
    let _e196 = temporalCurrentClip_1[3u];
    currentNdc = (_e193.xy / vec2(_e196));
    let _e199 = temporalPreviousClip_1;
    let _e202 = temporalPreviousClip_1[3u];
    previousNdc = (_e199.xy / vec2(_e202));
    let _e205 = currentNdc;
    param_2 = _e205;
    let _e206 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e207 = !(_e206);
    phi_176_ = _e207;
    if !(_e207) {
        let _e209 = previousNdc;
        param_3 = _e209;
        let _e210 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_176_ = !(_e210);
    }
    let _e213 = phi_176_;
    if _e213 {
        return;
    }
    let _e214 = currentNdc;
    currentUv = ((_e214 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e217 = previousNdc;
    previousUv = ((_e217 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e220 = currentUv;
    let _e221 = previousUv;
    velocity = (_e220 - _e221);
    let _e223 = velocity;
    param_4 = _e223;
    let _e224 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e224) {
        return;
    }
    let _e226 = velocity;
    out_temporal_velocity = _e226;
    let _e227 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e227, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e158 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e158 + 0.5f));
    let _e163 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e165 = fogType;
    let _e168 = fogType;
    return (((_e163 > 0.5f) && (_e165 >= 1i)) && (_e168 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e158 = wired_advanced_fog_enabled_u0028_();
    if !(_e158) {
        return 0f;
    }
    let _e161 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e161, 0.000001f));
    let _e166 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e166 + 0.5f));
    let _e169 = fogType_1;
    if (_e169 == 1i) {
        let _e173 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e173 <= 0f) {
            return 0f;
        }
        let _e175 = viewDepth;
        let _e178 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e175 / _e178), 0f, 1f);
    }
    let _e183 = unnamed.advancedFogColorDensity[3u];
    let _e185 = viewDepth;
    opticalDepth = (max(_e183, 0f) * _e185);
    let _e187 = fogType_1;
    if (_e187 == 2i) {
        let _e189 = opticalDepth;
        return clamp((1f - exp(-(_e189))), 0f, 1f);
    }
    let _e194 = opticalDepth;
    let _e195 = opticalDepth;
    return clamp((1f - exp(-((_e194 * _e195)))), 0f, 1f);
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

    let _e168 = (*hist)[1u];
    let _e169 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e168 * _e169) - 1f))));
    let _e176 = (*hist)[0u];
    raw = clamp(_e176, 0f, 1f);
    let _e178 = raw;
    let _e179 = raw;
    let _e183 = confidence;
    v = mix(1f, (_e178 * (0.35f + (0.65f * _e179))), _e183);
    let _e185 = (*tint);
    c = clamp(_e185, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e187 = c;
    let _e190 = v;
    let _e192 = c;
    let _e196 = v;
    let _e198 = c;
    let _e202 = v;
    bounce = (((((((((_e187 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e190) - (_e192 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e196) + (_e198 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e202);
    let _e204 = (*baked);
    light = dot(_e204, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e206 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e206)));
    let _e210 = weight;
    let _e212 = v;
    let _e214 = v;
    gain = (1f - (((0.72f * _e210) * _e212) * (1f - _e214)));
    let _e218 = gain;
    let _e219 = bounce;
    let _e220 = v;
    let _e223 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e219, vec3(_e220), vec3<f32>(1f, 1f, 1f)), vec3(_e223)) * _e218);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e158 = (*rgb);
    let _e161 = unnamed.worldLightParams[0u];
    boosted = (_e158 * _e161);
    let _e164 = boosted[0u];
    let _e166 = boosted[1u];
    let _e168 = boosted[2u];
    peak = max(_e164, max(_e166, _e168));
    let _e171 = peak;
    if (_e171 > 1f) {
        let _e173 = peak;
        let _e174 = boosted;
        boosted = (_e174 / vec3(_e173));
    }
    let _e177 = boosted;
    return _e177;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e159 = (*c_1);
    (*c_1) = max(_e159, vec3<f32>(0f, 0f, 0f));
    let _e161 = (*c_1);
    cutoff = (_e161 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e163 = (*c_1);
    lo = (_e163 / vec3(12.92f));
    let _e166 = (*c_1);
    hi = pow(((_e166 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e171 = hi;
    let _e172 = lo;
    let _e173 = cutoff;
    return mix(_e171, _e172, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e173));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e161 = (*role);
    let _e163 = (*role);
    let _e168 = unnamed.packed_indices[(_e161 / 4u)][(_e163 % 4u)];
    let _e171 = (*role);
    let _e173 = (*role);
    let _e178 = unnamed.packed_indices[(_e171 / 4u)][(_e173 % 4u)];
    let _e183 = (*uv);
    let _e184 = textureSample(wired_bindless_images[(_e168 & 4095u)], wired_bindless_samplers[((_e178 >> bitcast<u32>(12i)) & 255u)], _e183);
    c_2 = _e184;
    let _e185 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e185))) == 0i) {
        let _e190 = c_2;
        param_5 = _e190.xyz;
        let _e192 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e192.x;
        c_2[1u] = _e192.y;
        c_2[2u] = _e192.z;
    }
    let _e199 = (*slot);
    if (lightmap_slot == (_e199 + 1i)) {
        let _e202 = c_2;
        param_6 = _e202.xyz;
        let _e204 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e204.x;
        c_2[1u] = _e204.y;
        c_2[2u] = _e204.z;
    }
    let _e211 = c_2;
    return _e211;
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

    let _e223 = (*lower);
    lo_1 = _e223.xyz;
    let _e225 = (*upper);
    hi_1 = _e225.xyz;
    let _e227 = (*ray);
    let _e230 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e227)) / max(abs(_e230), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e234 = lo_1;
    let _e235 = (*eye);
    let _e237 = inv;
    a = ((_e234 - _e235) * _e237);
    let _e239 = hi_1;
    let _e240 = (*eye);
    let _e242 = inv;
    b = ((_e239 - _e240) * _e242);
    let _e244 = a;
    let _e245 = b;
    nearT = min(_e244, _e245);
    let _e247 = a;
    let _e248 = b;
    farT = max(_e247, _e248);
    let _e251 = nearT[0u];
    let _e253 = nearT[1u];
    let _e255 = nearT[2u];
    enter = max(0f, max(_e251, max(_e253, _e255)));
    let _e260 = farT[0u];
    let _e262 = farT[1u];
    let _e264 = farT[2u];
    leave = min(1f, min(_e260, min(_e262, _e264)));
    let _e268 = leave;
    let _e269 = enter;
    if (_e268 <= _e269) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e272 = (*lower)[3u];
    let _e274 = scale;
    p = floor((vec4(_e272) / _e274));
    let _e278 = (*upper)[3u];
    let _e280 = scale;
    q = floor((vec4(_e278) / _e280));
    let _e283 = p;
    let _e284 = p;
    p = ((_e283 - (floor((_e284 / vec4(64f))) * 64f)) / vec4(63f));
    let _e292 = q;
    let _e293 = q;
    q = ((_e292 - (floor((_e293 / vec4(64f))) * 64f)) / vec4(63f));
    let _e301 = hi_1;
    let _e302 = lo_1;
    extent = ((_e301 - _e302) + vec3<f32>(0f, 0f, 128f));
    let _e305 = lo_1;
    let _e306 = p;
    let _e308 = extent;
    lightA = (_e305 + (_e306.xyz * _e308));
    let _e311 = lo_1;
    let _e312 = q;
    let _e314 = extent;
    lightB = (_e311 + (_e312.xyz * _e314));
    let _e318 = hi_1[2u];
    let _e320 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e318 - _e320) * 0.4f)));
    let _e325 = (*ray);
    distanceToSurface = max(length(_e325), 0.0001f);
    let _e328 = (*ray);
    let _e329 = distanceToSurface;
    direction = (_e328 / vec3(_e329));
    let _e332 = leave;
    let _e333 = enter;
    strideT = ((_e332 - _e333) * 0.25f);
    let _e336 = distanceToSurface;
    let _e337 = strideT;
    let _e339 = (*extinction);
    stepStops = ((_e336 * _e337) * _e339);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e341 = lo_1;
    let _e342 = (*lamp);
    let _e345 = (*lamp)[3u];
    gridLo = max(_e341, (_e342.xyz - vec3(_e345)));
    let _e349 = hi_1;
    let _e350 = (*lamp);
    let _e353 = (*lamp)[3u];
    gridHi = min(_e349, (_e350.xyz + vec3(_e353)));
    let _e357 = gridHi;
    let _e358 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e357 - _e358), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e362 = i;
        if (_e362 < 4i) {
            let _e364 = (*eye);
            let _e365 = (*ray);
            let _e366 = enter;
            let _e367 = i;
            let _e370 = strideT;
            pos = (_e364 + (_e365 * (_e366 + ((f32(_e367) + 0.5f) * _e370))));
            let _e376 = hi_1[2u];
            let _e378 = pos[2u];
            height = max((_e376 - _e378), 0f);
            let _e381 = pos;
            fold = sin(dot(_e381, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e384 = fold;
            let _e385 = pos;
            let _e387 = fold;
            strata = (_e384 * sin((dot(_e385, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e387)));
            let _e391 = height;
            let _e392 = strata;
            layer = max(0f, (_e391 * (1f + (0.32f * _e392))));
            let _e397 = edge;
            let _e398 = layer;
            let _e400 = height;
            let _e406 = strata;
            density = ((smoothstep(0f, _e397, _e398) * (0.78f + (0.42f * min((_e400 / 64f), 1f)))) * (1f + (0.22f * _e406)));
            let _e410 = transmission;
            let _e411 = stepStops;
            let _e413 = density;
            nextT = (_e410 * exp2((-(_e411) * _e413)));
            let _e417 = lightA;
            let _e418 = pos;
            da = (_e417 - _e418);
            let _e420 = lightB;
            let _e421 = pos;
            db = (_e420 - _e421);
            let _e423 = da;
            let _e424 = da;
            fallA = (16384f / (16384f + dot(_e423, _e424)));
            let _e428 = db;
            let _e429 = db;
            fallB = (16384f / (16384f + dot(_e428, _e429)));
            let _e434 = p[3u];
            let _e435 = fallA;
            let _e437 = direction;
            let _e438 = da;
            let _e441 = fallA;
            let _e448 = q[3u];
            let _e449 = fallB;
            let _e451 = direction;
            let _e452 = db;
            let _e455 = fallB;
            direct = (((_e434 * _e435) * (1f + (((0.65f * dot(_e437, _e438)) * sqrt(_e441)) / 128f))) + ((_e448 * _e449) * (1f + (((0.65f * dot(_e451, _e452)) * sqrt(_e455)) / 128f))));
            let _e463 = p[3u];
            let _e465 = q[3u];
            let _e469 = direct;
            source = ((1f - (0.12f * max(_e463, _e465))) + (1.1f * _e469));
            let _e472 = transmission;
            let _e473 = nextT;
            let _e475 = source;
            let _e477 = scatter;
            scatter = (_e477 + ((_e472 - _e473) * _e475));
            let _e479 = (*lamp);
            let _e481 = pos;
            toLamp = (_e479.xyz - _e481);
            let _e483 = toLamp;
            let _e484 = toLamp;
            d2_ = dot(_e483, _e484);
            let _e487 = (*lamp)[3u];
            let _e488 = (_e487 > 0f);
            phi_797_ = _e488;
            if _e488 {
                let _e489 = d2_;
                let _e491 = (*lamp)[3u];
                let _e493 = (*lamp)[3u];
                phi_797_ = (_e489 < (_e491 * _e493));
            }
            let _e497 = phi_797_;
            if _e497 {
                let _e498 = pos;
                let _e499 = gridLo;
                let _e501 = gridScale;
                uv_1 = clamp((((_e498 - _e499) * _e501) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e505 = uv_1;
                cell = min(floor(_e505), vec3<f32>(6f, 6f, 1f));
                let _e508 = uv_1;
                let _e509 = cell;
                w = (_e508 - _e509);
                let _e512 = cell[0u];
                x = i32(_e512);
                let _e514 = x;
                if (_e514 < 4i) {
                    let _e516 = x;
                    let _e519 = (*maskA)[(_e516 & 3i)];
                    local = _e519;
                } else {
                    let _e520 = x;
                    let _e523 = (*maskB)[(_e520 & 3i)];
                    local = _e523;
                }
                let _e524 = local;
                a0_ = _e524;
                let _e525 = x;
                if (_e525 < 3i) {
                    let _e527 = x;
                    let _e531 = (*maskA)[((_e527 + 1i) & 3i)];
                    local_1 = _e531;
                } else {
                    let _e532 = x;
                    let _e536 = (*maskB)[((_e532 + 1i) & 3i)];
                    local_1 = _e536;
                }
                let _e537 = local_1;
                a1_ = _e537;
                let _e538 = a0_;
                let _e539 = a1_;
                let _e540 = a0_;
                let _e541 = a1_;
                let _e544 = cell[1u];
                let _e547 = cell[2u];
                packedBits = ((vec4<f32>(_e538, _e539, _e540, _e541) * exp2((-(_e544) - (8f * _e547)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e553 = packedBits;
                bits = floor(_e553);
                let _e555 = bits;
                shifted = floor((_e555 * 0.5f));
                let _e558 = bits;
                let _e559 = shifted;
                let _e562 = shifted;
                let _e563 = shifted;
                let _e569 = w[1u];
                vis = mix((_e558 - (_e559 * 2f)), (_e562 - (floor((_e563 * 0.5f)) * 2f)), vec4(_e569));
                let _e572 = vis;
                let _e574 = vis;
                let _e577 = w[0u];
                slices = mix(_e572.xz, _e574.yw, vec2(_e577));
                let _e581 = slices[0u];
                let _e583 = slices[1u];
                let _e585 = w[2u];
                visibility = mix(_e581, _e583, _e585);
                let _e587 = d2_;
                let _e589 = (*lamp)[3u];
                let _e591 = (*lamp)[3u];
                radial = (1f - (_e587 / (_e589 * _e591)));
                let _e595 = direction;
                let _e596 = toLamp;
                let _e598 = d2_;
                mu = (dot(_e595, _e596) / sqrt((_e598 + 64f)));
                let _e602 = mu;
                denom = (1.2025f - (0.9f * _e602));
                let _e605 = denom;
                let _e606 = denom;
                phase = (0.7975f / (_e605 * sqrt(_e606)));
                let _e610 = transmission;
                let _e611 = nextT;
                let _e613 = visibility;
                let _e615 = radial;
                let _e617 = radial;
                let _e619 = phase;
                let _e621 = shaft;
                shaft = (_e621 + (((((_e610 - _e611) * _e613) * _e615) * _e617) * _e619));
            }
            let _e623 = nextT;
            transmission = _e623;
            continue;
        } else {
            break;
        }
        continuing {
            let _e624 = i;
            i = (_e624 + 1i);
        }
    }
    let _e626 = transmission;
    let _e627 = scatter;
    let _e628 = shaft;
    return vec3<f32>(_e626, _e627, _e628);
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_25: vec3<f32>;
    var param_26: vec3<f32>;
    var param_27: vec2<f32>;
    var param_28: f32;
    var fogAmount: f32;
    var param_29: f32;
    var param_30: vec4<f32>;
    var phi_1286_: bool;
    var phi_1361_: bool;

    let _e202 = unnamed.fogEyeT[3u];
    if (_e202 > 0f) {
        let _e204 = fog_tex_coord_1;
        let _e206 = unnamed.fogEyeT;
        let _e210 = unnamed.fogEyeT;
        param_7 = _e210.xyz;
        param_8 = (_e204 - _e206.xyz);
        let _e213 = unnamed.fogDistanceVector;
        param_9 = _e213;
        let _e215 = unnamed.fogDepthVector;
        param_10 = _e215;
        let _e218 = unnamed.fogEyeT[3u];
        param_11 = _e218;
        let _e220 = unnamed.fogLamp;
        param_12 = _e220;
        let _e222 = unnamed.fogMaskA;
        param_13 = _e222;
        let _e224 = unnamed.fogMaskB;
        param_14 = _e224;
        let _e225 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e225;
        let _e227 = transfer[0u];
        opacity = (1f - _e227);
        let _e230 = unnamed.fogColor;
        let _e233 = transfer[1u];
        let _e236 = unnamed.fogRgb;
        let _e239 = transfer[2u];
        let _e242 = opacity;
        let _e245 = (((_e230.xyz * _e233) + (_e236.xyz * _e239)) / vec3(max(_e242, 0.000001f)));
        let _e246 = opacity;
        let _e249 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e245.x, _e245.y, _e245.z, (_e246 * _e249));
    } else {
        let _e258 = unnamed.packed_indices[0i][3u];
        let _e264 = unnamed.packed_indices[0i][3u];
        let _e269 = fog_tex_coord_1;
        let _e271 = textureSample(wired_bindless_images[(_e258 & 4095u)], wired_bindless_samplers[((_e264 >> bitcast<u32>(12i)) & 255u)], _e269.xy);
        let _e273 = unnamed.fogColor;
        fog = (_e271 * _e273);
    }
    let _e275 = frag_color0In_1;
    param_15 = _e275.xyz;
    let _e277 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e279 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e277.x, _e277.y, _e277.z, _e279);
    param_16 = 0u;
    let _e284 = frag_tex_coord0_1;
    param_17 = _e284;
    param_18 = 0i;
    let _e285 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e285;
    param_19 = 1u;
    let _e286 = frag_tex_coord1_1;
    param_20 = _e286;
    param_21 = 1i;
    let _e287 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor1_ = _e287;
    param_22 = 2u;
    let _e288 = frag_tex_coord2_1;
    param_23 = _e288;
    param_24 = 2i;
    let _e289 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_22), (&param_23), (&param_24));
    sampledColor2_ = _e289;
    let _e290 = sampledColor0_;
    let _e291 = frag_color0_;
    color0_ = (_e290 * _e291);
    if override_type_3_ {
        let _e293 = sampledColor1_;
        color1_ = _e293;
        let _e294 = sampledColor2_;
        color2_ = _e294;
        let _e295 = color0_;
        let _e297 = color1_;
        let _e300 = color2_;
        let _e302 = ((_e295.xyz + _e297.xyz) + _e300.xyz);
        let _e304 = color0_[3u];
        let _e306 = color1_[3u];
        let _e309 = color2_[3u];
        base = vec4<f32>(_e302.x, _e302.y, _e302.z, ((_e304 * _e306) * _e309));
    } else {
        if override_type_3_1 {
            let _e315 = sampledColor1_;
            let _e316 = frag_color0_;
            color1_1 = (_e315 * _e316);
            let _e318 = sampledColor2_;
            let _e319 = frag_color0_;
            color2_1 = (_e318 * _e319);
            let _e321 = color0_;
            let _e323 = color1_1;
            let _e326 = color2_1;
            let _e328 = ((_e321.xyz + _e323.xyz) + _e326.xyz);
            let _e330 = color0_[3u];
            let _e332 = color1_1[3u];
            let _e335 = color2_1[3u];
            base = vec4<f32>(_e328.x, _e328.y, _e328.z, ((_e330 * _e332) * _e335));
        } else {
            let _e341 = sampledColor1_;
            color1_2 = _e341;
            let _e342 = sampledColor2_;
            color2_2 = _e342;
            let _e343 = color0_;
            let _e345 = color1_2;
            let _e348 = color2_2;
            let _e350 = ((_e343.xyz * _e345.xyz) * _e348.xyz);
            base[0u] = _e350.x;
            base[1u] = _e350.y;
            base[2u] = _e350.z;
            let _e358 = color0_[3u];
            let _e360 = color1_2[3u];
            let _e363 = color2_2[3u];
            base[3u] = ((_e358 * _e360) * _e363);
        }
    }
    phi_1286_ = override_type_3_2;
    if override_type_3_2 {
        let _e367 = unnamed.worldLightParams;
        phi_1286_ = any((_e367.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e372 = phi_1286_;
    if _e372 {
        let _e375 = unnamed.worldLightParams[1u];
        wetness = clamp(_e375, 0f, 1f);
        let _e379 = unnamed.worldLightParams[2u];
        frost = clamp(_e379, 0f, 1f);
        let _e381 = base;
        luminance = dot(_e381.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e384 = wetness;
        let _e386 = base;
        let _e388 = (_e386.xyz * mix(1f, 0.82f, _e384));
        base[0u] = _e388.x;
        base[1u] = _e388.y;
        base[2u] = _e388.z;
        let _e395 = base;
        let _e397 = luminance;
        let _e399 = luminance;
        let _e401 = luminance;
        let _e403 = frost;
        let _e406 = mix(_e395.xyz, vec3<f32>((_e397 * 0.88f), (_e399 * 0.94f), _e401), vec3((_e403 * 0.55f)));
        base[0u] = _e406.x;
        base[1u] = _e406.y;
        base[2u] = _e406.z;
    }
    let _e415 = unnamed.materialFactors[0u];
    if (_e415 >= 0f) {
        let _e418 = unnamed.materialBaseColor;
        let _e419 = base;
        base = (_e419 * _e418);
    }
    let _e424 = unnamed.packed_indices[2i][3u];
    let _e426 = ((_e424 != 0u) && override_type_3_3);
    phi_1361_ = _e426;
    if _e426 {
        let _e427 = textureDimensions(gtaoMap, 0i);
        phi_1361_ = (vec2<i32>(_e427).x > 8i);
    }
    let _e432 = phi_1361_;
    if _e432 {
        let _e433 = sampledColor0_;
        tint_1 = _e433.xyz;
        if override_type_3_4 {
            let _e435 = sampledColor1_;
            tint_1 = _e435.xyz;
        }
        let _e437 = sampledColor0_;
        baked_1 = _e437.xyz;
        if override_type_3_5 {
            let _e439 = sampledColor1_;
            baked_1 = _e439.xyz;
        }
        if override_type_3_6 {
            let _e441 = sampledColor2_;
            baked_1 = _e441.xyz;
        }
        let _e443 = gl_FragCoord_1;
        let _e446 = textureLoad(gtaoMap, vec2<i32>(_e443.xy), 0i);
        let _e447 = tint_1;
        param_25 = _e447;
        let _e448 = baked_1;
        param_26 = _e448;
        param_27 = _e446.xy;
        let _e451 = gl_FragCoord_1[3u];
        param_28 = _e451;
        let _e452 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28));
        let _e453 = base;
        let _e455 = (_e453.xyz * _e452);
        base[0u] = _e455.x;
        base[1u] = _e455.y;
        base[2u] = _e455.z;
    }
    let _e462 = color0_;
    let _e465 = unnamed.emissionRadiance;
    let _e468 = base;
    let _e470 = (_e468.xyz + (_e462.xyz * _e465.xyz));
    base[0u] = _e470.x;
    base[1u] = _e470.y;
    base[2u] = _e470.z;
    let _e477 = wired_advanced_fog_enabled_u0028_();
    if _e477 {
        let _e478 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e478;
        if override_type_3_7 {
            let _e479 = fogAmount;
            let _e481 = base;
            let _e483 = (_e481.xyz * (1f - _e479));
            base[0u] = _e483.x;
            base[1u] = _e483.y;
            base[2u] = _e483.z;
        } else {
            if override_type_3_8 {
                let _e490 = fogAmount;
                let _e492 = base;
                base = (_e492 * (1f - _e490));
            } else {
                if override_type_3_9 {
                    let _e494 = fogAmount;
                    let _e497 = base[3u];
                    base[3u] = (_e497 * (1f - _e494));
                } else {
                    let _e500 = base;
                    let _e503 = unnamed.advancedFogColorDensity;
                    let _e505 = fogAmount;
                    let _e507 = mix(_e500.xyz, _e503.xyz, vec3(_e505));
                    base[0u] = _e507.x;
                    base[1u] = _e507.y;
                    base[2u] = _e507.z;
                }
            }
        }
    } else {
        if override_type_3_10 {
            let _e514 = base;
            let _e517 = fog[3u];
            let _e519 = (_e514.xyz * (1f - _e517));
            base[0u] = _e519.x;
            base[1u] = _e519.y;
            base[2u] = _e519.z;
        } else {
            if override_type_3_11 {
                let _e526 = base;
                let _e528 = fog[3u];
                base = (_e526 * (1f - _e528));
            } else {
                if override_type_3_12 {
                    let _e532 = base[3u];
                    let _e534 = fog[3u];
                    base[3u] = (_e532 * (1f - _e534));
                } else {
                    let _e538 = base;
                    let _e539 = fog;
                    let _e541 = fog[3u];
                    base = mix(_e538, _e539, vec4(_e541));
                }
            }
        }
    }
    if override_type_3_13 {
        let _e545 = base[3u];
        if (_e545 == 0f) {
            discard;
        }
    } else {
        if override_type_3_14 {
            let _e547 = base;
            let _e549 = base;
            if (dot(_e547.xyz, _e549.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e553 = base;
    out_color = _e553;
    param_29 = 1f;
    let _e554 = base;
    param_30 = _e554;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_29), (&param_30));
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
