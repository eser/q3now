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
override override_type_3_9: bool = (lightmap_slot != 0i);
override override_type_3_10: bool = (lightmap_slot == 1i);
override override_type_3_11: bool = (lightmap_slot == 2i);
@id(10) override acff: i32 = 0i;
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
override override_type_3_15: bool = (acff == 1i);
override override_type_3_16: bool = (acff == 2i);
override override_type_3_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_18: bool = (discard_mode == 1i);
override override_type_3_19: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_97_: bool;

    let _e161 = (*value);
    let _e162 = (*value);
    let _e164 = all((_e161 == _e162));
    phi_97_ = _e164;
    if _e164 {
        let _e165 = (*value);
        phi_97_ = all((abs(_e165) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e170 = phi_97_;
    return _e170;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_82_: bool;

    let _e161 = (*value_1);
    let _e162 = (*value_1);
    let _e164 = all((_e161 == _e162));
    phi_82_ = _e164;
    if _e164 {
        let _e165 = (*value_1);
        phi_82_ = all((abs(_e165) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e170 = phi_82_;
    return _e170;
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
    let _e172 = temporalOutcome_1;
    let _e173 = (_e172 != 1u);
    phi_121_ = _e173;
    if !(_e173) {
        let _e175 = temporalCurrentClip_1;
        param = _e175;
        let _e176 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_121_ = !(_e176);
    }
    let _e179 = phi_121_;
    phi_130_ = _e179;
    if !(_e179) {
        let _e181 = temporalPreviousClip_1;
        param_1 = _e181;
        let _e182 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_130_ = !(_e182);
    }
    let _e185 = phi_130_;
    phi_140_ = _e185;
    if !(_e185) {
        let _e188 = temporalCurrentClip_1[3u];
        phi_140_ = (_e188 <= 0.000001f);
    }
    let _e191 = phi_140_;
    phi_147_ = _e191;
    if !(_e191) {
        let _e194 = temporalPreviousClip_1[3u];
        phi_147_ = (_e194 <= 0.000001f);
    }
    let _e197 = phi_147_;
    if _e197 {
        return;
    }
    let _e198 = temporalCurrentClip_1;
    let _e201 = temporalCurrentClip_1[3u];
    currentNdc = (_e198.xy / vec2(_e201));
    let _e204 = temporalPreviousClip_1;
    let _e207 = temporalPreviousClip_1[3u];
    previousNdc = (_e204.xy / vec2(_e207));
    let _e210 = currentNdc;
    param_2 = _e210;
    let _e211 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e212 = !(_e211);
    phi_176_ = _e212;
    if !(_e212) {
        let _e214 = previousNdc;
        param_3 = _e214;
        let _e215 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_176_ = !(_e215);
    }
    let _e218 = phi_176_;
    if _e218 {
        return;
    }
    let _e219 = currentNdc;
    currentUv = ((_e219 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e222 = previousNdc;
    previousUv = ((_e222 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e225 = currentUv;
    let _e226 = previousUv;
    velocity = (_e225 - _e226);
    let _e228 = velocity;
    param_4 = _e228;
    let _e229 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e229) {
        return;
    }
    let _e231 = velocity;
    out_temporal_velocity = _e231;
    let _e232 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e232, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e163 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e163 + 0.5f));
    let _e168 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e170 = fogType;
    let _e173 = fogType;
    return (((_e168 > 0.5f) && (_e170 >= 1i)) && (_e173 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e163 = wired_advanced_fog_enabled_u0028_();
    if !(_e163) {
        return 0f;
    }
    let _e166 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e166, 0.000001f));
    let _e171 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e171 + 0.5f));
    let _e174 = fogType_1;
    if (_e174 == 1i) {
        let _e178 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e178 <= 0f) {
            return 0f;
        }
        let _e180 = viewDepth;
        let _e183 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e180 / _e183), 0f, 1f);
    }
    let _e188 = unnamed.advancedFogColorDensity[3u];
    let _e190 = viewDepth;
    opticalDepth = (max(_e188, 0f) * _e190);
    let _e192 = fogType_1;
    if (_e192 == 2i) {
        let _e194 = opticalDepth;
        return clamp((1f - exp(-(_e194))), 0f, 1f);
    }
    let _e199 = opticalDepth;
    let _e200 = opticalDepth;
    return clamp((1f - exp(-((_e199 * _e200)))), 0f, 1f);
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

    let _e173 = (*hist)[1u];
    let _e174 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e173 * _e174) - 1f))));
    let _e181 = (*hist)[0u];
    raw = clamp(_e181, 0f, 1f);
    let _e183 = raw;
    let _e184 = raw;
    let _e188 = confidence;
    v = mix(1f, (_e183 * (0.35f + (0.65f * _e184))), _e188);
    let _e190 = (*tint);
    c = clamp(_e190, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e192 = c;
    let _e195 = v;
    let _e197 = c;
    let _e201 = v;
    let _e203 = c;
    let _e207 = v;
    bounce = (((((((((_e192 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e195) - (_e197 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e201) + (_e203 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e207);
    let _e209 = (*baked);
    light = dot(_e209, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e211 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e211)));
    let _e215 = weight;
    let _e217 = v;
    let _e219 = v;
    gain = (1f - (((0.72f * _e215) * _e217) * (1f - _e219)));
    let _e223 = gain;
    let _e224 = bounce;
    let _e225 = v;
    let _e228 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e224, vec3(_e225), vec3<f32>(1f, 1f, 1f)), vec3(_e228)) * _e223);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e163 = (*rgb);
    let _e166 = unnamed.worldLightParams[0u];
    boosted = (_e163 * _e166);
    let _e169 = boosted[0u];
    let _e171 = boosted[1u];
    let _e173 = boosted[2u];
    peak = max(_e169, max(_e171, _e173));
    let _e176 = peak;
    if (_e176 > 1f) {
        let _e178 = peak;
        let _e179 = boosted;
        boosted = (_e179 / vec3(_e178));
    }
    let _e182 = boosted;
    return _e182;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e164 = (*c_1);
    (*c_1) = max(_e164, vec3<f32>(0f, 0f, 0f));
    let _e166 = (*c_1);
    cutoff = (_e166 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e168 = (*c_1);
    lo = (_e168 / vec3(12.92f));
    let _e171 = (*c_1);
    hi = pow(((_e171 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e176 = hi;
    let _e177 = lo;
    let _e178 = cutoff;
    return mix(_e176, _e177, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e178));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e166 = (*role);
    let _e168 = (*role);
    let _e173 = unnamed.packed_indices[(_e166 / 4u)][(_e168 % 4u)];
    let _e176 = (*role);
    let _e178 = (*role);
    let _e183 = unnamed.packed_indices[(_e176 / 4u)][(_e178 % 4u)];
    let _e188 = (*uv);
    let _e189 = textureSample(wired_bindless_images[(_e173 & 4095u)], wired_bindless_samplers[((_e183 >> bitcast<u32>(12i)) & 255u)], _e188);
    c_2 = _e189;
    let _e190 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e190))) == 0i) {
        let _e195 = c_2;
        param_5 = _e195.xyz;
        let _e197 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e197.x;
        c_2[1u] = _e197.y;
        c_2[2u] = _e197.z;
    }
    let _e204 = (*slot);
    if (lightmap_slot == (_e204 + 1i)) {
        let _e207 = c_2;
        param_6 = _e207.xyz;
        let _e209 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e209.x;
        c_2[1u] = _e209.y;
        c_2[2u] = _e209.z;
    }
    let _e216 = c_2;
    return _e216;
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

    let _e228 = (*lower);
    lo_1 = _e228.xyz;
    let _e230 = (*upper);
    hi_1 = _e230.xyz;
    let _e232 = (*ray);
    let _e235 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e232)) / max(abs(_e235), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e239 = lo_1;
    let _e240 = (*eye);
    let _e242 = inv;
    a = ((_e239 - _e240) * _e242);
    let _e244 = hi_1;
    let _e245 = (*eye);
    let _e247 = inv;
    b = ((_e244 - _e245) * _e247);
    let _e249 = a;
    let _e250 = b;
    nearT = min(_e249, _e250);
    let _e252 = a;
    let _e253 = b;
    farT = max(_e252, _e253);
    let _e256 = nearT[0u];
    let _e258 = nearT[1u];
    let _e260 = nearT[2u];
    enter = max(0f, max(_e256, max(_e258, _e260)));
    let _e265 = farT[0u];
    let _e267 = farT[1u];
    let _e269 = farT[2u];
    leave = min(1f, min(_e265, min(_e267, _e269)));
    let _e273 = leave;
    let _e274 = enter;
    if (_e273 <= _e274) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e277 = (*lower)[3u];
    let _e279 = scale;
    p = floor((vec4(_e277) / _e279));
    let _e283 = (*upper)[3u];
    let _e285 = scale;
    q = floor((vec4(_e283) / _e285));
    let _e288 = p;
    let _e289 = p;
    p = ((_e288 - (floor((_e289 / vec4(64f))) * 64f)) / vec4(63f));
    let _e297 = q;
    let _e298 = q;
    q = ((_e297 - (floor((_e298 / vec4(64f))) * 64f)) / vec4(63f));
    let _e306 = hi_1;
    let _e307 = lo_1;
    extent = ((_e306 - _e307) + vec3<f32>(0f, 0f, 128f));
    let _e310 = lo_1;
    let _e311 = p;
    let _e313 = extent;
    lightA = (_e310 + (_e311.xyz * _e313));
    let _e316 = lo_1;
    let _e317 = q;
    let _e319 = extent;
    lightB = (_e316 + (_e317.xyz * _e319));
    let _e323 = hi_1[2u];
    let _e325 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e323 - _e325) * 0.4f)));
    let _e330 = (*ray);
    distanceToSurface = max(length(_e330), 0.0001f);
    let _e333 = (*ray);
    let _e334 = distanceToSurface;
    direction = (_e333 / vec3(_e334));
    let _e337 = leave;
    let _e338 = enter;
    strideT = ((_e337 - _e338) * 0.25f);
    let _e341 = distanceToSurface;
    let _e342 = strideT;
    let _e344 = (*extinction);
    stepStops = ((_e341 * _e342) * _e344);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e346 = lo_1;
    let _e347 = (*lamp);
    let _e350 = (*lamp)[3u];
    gridLo = max(_e346, (_e347.xyz - vec3(_e350)));
    let _e354 = hi_1;
    let _e355 = (*lamp);
    let _e358 = (*lamp)[3u];
    gridHi = min(_e354, (_e355.xyz + vec3(_e358)));
    let _e362 = gridHi;
    let _e363 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e362 - _e363), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e367 = i;
        if (_e367 < 4i) {
            let _e369 = (*eye);
            let _e370 = (*ray);
            let _e371 = enter;
            let _e372 = i;
            let _e375 = strideT;
            pos = (_e369 + (_e370 * (_e371 + ((f32(_e372) + 0.5f) * _e375))));
            let _e381 = hi_1[2u];
            let _e383 = pos[2u];
            height = max((_e381 - _e383), 0f);
            let _e386 = pos;
            fold = sin(dot(_e386, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e389 = fold;
            let _e390 = pos;
            let _e392 = fold;
            strata = (_e389 * sin((dot(_e390, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e392)));
            let _e396 = height;
            let _e397 = strata;
            layer = max(0f, (_e396 * (1f + (0.32f * _e397))));
            let _e402 = edge;
            let _e403 = layer;
            let _e405 = height;
            let _e411 = strata;
            density = ((smoothstep(0f, _e402, _e403) * (0.78f + (0.42f * min((_e405 / 64f), 1f)))) * (1f + (0.22f * _e411)));
            let _e415 = transmission;
            let _e416 = stepStops;
            let _e418 = density;
            nextT = (_e415 * exp2((-(_e416) * _e418)));
            let _e422 = lightA;
            let _e423 = pos;
            da = (_e422 - _e423);
            let _e425 = lightB;
            let _e426 = pos;
            db = (_e425 - _e426);
            let _e428 = da;
            let _e429 = da;
            fallA = (16384f / (16384f + dot(_e428, _e429)));
            let _e433 = db;
            let _e434 = db;
            fallB = (16384f / (16384f + dot(_e433, _e434)));
            let _e439 = p[3u];
            let _e440 = fallA;
            let _e442 = direction;
            let _e443 = da;
            let _e446 = fallA;
            let _e453 = q[3u];
            let _e454 = fallB;
            let _e456 = direction;
            let _e457 = db;
            let _e460 = fallB;
            direct = (((_e439 * _e440) * (1f + (((0.65f * dot(_e442, _e443)) * sqrt(_e446)) / 128f))) + ((_e453 * _e454) * (1f + (((0.65f * dot(_e456, _e457)) * sqrt(_e460)) / 128f))));
            let _e468 = p[3u];
            let _e470 = q[3u];
            let _e474 = direct;
            source = ((1f - (0.12f * max(_e468, _e470))) + (1.1f * _e474));
            let _e477 = transmission;
            let _e478 = nextT;
            let _e480 = source;
            let _e482 = scatter;
            scatter = (_e482 + ((_e477 - _e478) * _e480));
            let _e484 = (*lamp);
            let _e486 = pos;
            toLamp = (_e484.xyz - _e486);
            let _e488 = toLamp;
            let _e489 = toLamp;
            d2_ = dot(_e488, _e489);
            let _e492 = (*lamp)[3u];
            let _e493 = (_e492 > 0f);
            phi_797_ = _e493;
            if _e493 {
                let _e494 = d2_;
                let _e496 = (*lamp)[3u];
                let _e498 = (*lamp)[3u];
                phi_797_ = (_e494 < (_e496 * _e498));
            }
            let _e502 = phi_797_;
            if _e502 {
                let _e503 = pos;
                let _e504 = gridLo;
                let _e506 = gridScale;
                uv_1 = clamp((((_e503 - _e504) * _e506) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e510 = uv_1;
                cell = min(floor(_e510), vec3<f32>(6f, 6f, 1f));
                let _e513 = uv_1;
                let _e514 = cell;
                w = (_e513 - _e514);
                let _e517 = cell[0u];
                x = i32(_e517);
                let _e519 = x;
                if (_e519 < 4i) {
                    let _e521 = x;
                    let _e524 = (*maskA)[(_e521 & 3i)];
                    local = _e524;
                } else {
                    let _e525 = x;
                    let _e528 = (*maskB)[(_e525 & 3i)];
                    local = _e528;
                }
                let _e529 = local;
                a0_ = _e529;
                let _e530 = x;
                if (_e530 < 3i) {
                    let _e532 = x;
                    let _e536 = (*maskA)[((_e532 + 1i) & 3i)];
                    local_1 = _e536;
                } else {
                    let _e537 = x;
                    let _e541 = (*maskB)[((_e537 + 1i) & 3i)];
                    local_1 = _e541;
                }
                let _e542 = local_1;
                a1_ = _e542;
                let _e543 = a0_;
                let _e544 = a1_;
                let _e545 = a0_;
                let _e546 = a1_;
                let _e549 = cell[1u];
                let _e552 = cell[2u];
                packedBits = ((vec4<f32>(_e543, _e544, _e545, _e546) * exp2((-(_e549) - (8f * _e552)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e558 = packedBits;
                bits = floor(_e558);
                let _e560 = bits;
                shifted = floor((_e560 * 0.5f));
                let _e563 = bits;
                let _e564 = shifted;
                let _e567 = shifted;
                let _e568 = shifted;
                let _e574 = w[1u];
                vis = mix((_e563 - (_e564 * 2f)), (_e567 - (floor((_e568 * 0.5f)) * 2f)), vec4(_e574));
                let _e577 = vis;
                let _e579 = vis;
                let _e582 = w[0u];
                slices = mix(_e577.xz, _e579.yw, vec2(_e582));
                let _e586 = slices[0u];
                let _e588 = slices[1u];
                let _e590 = w[2u];
                visibility = mix(_e586, _e588, _e590);
                let _e592 = d2_;
                let _e594 = (*lamp)[3u];
                let _e596 = (*lamp)[3u];
                radial = (1f - (_e592 / (_e594 * _e596)));
                let _e600 = direction;
                let _e601 = toLamp;
                let _e603 = d2_;
                mu = (dot(_e600, _e601) / sqrt((_e603 + 64f)));
                let _e607 = mu;
                denom = (1.2025f - (0.9f * _e607));
                let _e610 = denom;
                let _e611 = denom;
                phase = (0.7975f / (_e610 * sqrt(_e611)));
                let _e615 = transmission;
                let _e616 = nextT;
                let _e618 = visibility;
                let _e620 = radial;
                let _e622 = radial;
                let _e624 = phase;
                let _e626 = shaft;
                shaft = (_e626 + (((((_e615 - _e616) * _e618) * _e620) * _e622) * _e624));
            }
            let _e628 = nextT;
            transmission = _e628;
            continue;
        } else {
            break;
        }
        continuing {
            let _e629 = i;
            i = (_e629 + 1i);
        }
    }
    let _e631 = transmission;
    let _e632 = scatter;
    let _e633 = shaft;
    return vec3<f32>(_e631, _e632, _e633);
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_23: vec3<f32>;
    var param_24: vec3<f32>;
    var param_25: vec2<f32>;
    var param_26: f32;
    var fogAmount: f32;
    var param_27: f32;
    var param_28: vec4<f32>;
    var phi_1354_: bool;
    var phi_1429_: bool;

    let _e206 = unnamed.fogEyeT[3u];
    if (_e206 > 0f) {
        let _e208 = fog_tex_coord_1;
        let _e210 = unnamed.fogEyeT;
        let _e214 = unnamed.fogEyeT;
        param_7 = _e214.xyz;
        param_8 = (_e208 - _e210.xyz);
        let _e217 = unnamed.fogDistanceVector;
        param_9 = _e217;
        let _e219 = unnamed.fogDepthVector;
        param_10 = _e219;
        let _e222 = unnamed.fogEyeT[3u];
        param_11 = _e222;
        let _e224 = unnamed.fogLamp;
        param_12 = _e224;
        let _e226 = unnamed.fogMaskA;
        param_13 = _e226;
        let _e228 = unnamed.fogMaskB;
        param_14 = _e228;
        let _e229 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e229;
        let _e231 = transfer[0u];
        opacity = (1f - _e231);
        let _e234 = unnamed.fogColor;
        let _e237 = transfer[1u];
        let _e240 = unnamed.fogRgb;
        let _e243 = transfer[2u];
        let _e246 = opacity;
        let _e249 = (((_e234.xyz * _e237) + (_e240.xyz * _e243)) / vec3(max(_e246, 0.000001f)));
        let _e250 = opacity;
        let _e253 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e249.x, _e249.y, _e249.z, (_e250 * _e253));
    } else {
        let _e262 = unnamed.packed_indices[0i][3u];
        let _e268 = unnamed.packed_indices[0i][3u];
        let _e273 = fog_tex_coord_1;
        let _e275 = textureSample(wired_bindless_images[(_e262 & 4095u)], wired_bindless_samplers[((_e268 >> bitcast<u32>(12i)) & 255u)], _e273.xy);
        let _e277 = unnamed.fogColor;
        fog = (_e275 * _e277);
    }
    let _e279 = frag_color0In_1;
    param_15 = _e279.xyz;
    let _e281 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e283 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e281.x, _e281.y, _e281.z, _e283);
    let _e288 = frag_color1In_1;
    param_16 = _e288.xyz;
    let _e290 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e292 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e290.x, _e290.y, _e290.z, _e292);
    param_17 = 0u;
    let _e297 = frag_tex_coord0_1;
    param_18 = _e297;
    param_19 = 0i;
    let _e298 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor0_ = _e298;
    param_20 = 1u;
    let _e299 = frag_tex_coord1_1;
    param_21 = _e299;
    param_22 = 1i;
    let _e300 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_20), (&param_21), (&param_22));
    sampledColor1_ = _e300;
    let _e301 = sampledColor0_;
    let _e302 = frag_color0_;
    color0_ = (_e301 * _e302);
    if override_type_3_2 {
        let _e304 = sampledColor1_;
        let _e305 = frag_color1_;
        color1_ = (_e304 * _e305);
        let _e307 = color0_;
        let _e309 = color1_;
        let _e311 = (_e307.xyz + _e309.xyz);
        let _e313 = color0_[3u];
        let _e315 = color1_[3u];
        base = vec4<f32>(_e311.x, _e311.y, _e311.z, (_e313 * _e315));
    } else {
        if override_type_3_3 {
            let _e321 = sampledColor1_;
            let _e322 = frag_color1_;
            color1_1 = (_e321 * _e322);
            let _e325 = color0_[3u];
            let _e326 = color0_;
            color0_ = (_e326 * _e325);
            let _e329 = color1_1[3u];
            let _e330 = color1_1;
            color1_1 = (_e330 * _e329);
            let _e332 = color0_;
            let _e334 = color1_1;
            let _e336 = (_e332.xyz + _e334.xyz);
            let _e338 = color0_[3u];
            let _e340 = color1_1[3u];
            base = vec4<f32>(_e336.x, _e336.y, _e336.z, (_e338 * _e340));
        } else {
            if override_type_3_4 {
                let _e346 = sampledColor1_;
                let _e347 = frag_color1_;
                color1_2 = (_e346 * _e347);
                let _e350 = color0_[3u];
                let _e352 = color0_;
                color0_ = (_e352 * (1f - _e350));
                let _e355 = color1_2[3u];
                let _e357 = color1_2;
                color1_2 = (_e357 * (1f - _e355));
                let _e359 = color0_;
                let _e361 = color1_2;
                let _e363 = (_e359.xyz + _e361.xyz);
                let _e365 = color0_[3u];
                let _e367 = color1_2[3u];
                base = vec4<f32>(_e363.x, _e363.y, _e363.z, (_e365 * _e367));
            } else {
                if override_type_3_5 {
                    let _e373 = sampledColor1_;
                    let _e374 = frag_color1_;
                    color1_3 = (_e373 * _e374);
                    let _e376 = color0_;
                    let _e377 = color1_3;
                    let _e379 = color1_3[3u];
                    base = mix(_e376, _e377, vec4(_e379));
                } else {
                    if override_type_3_6 {
                        let _e382 = sampledColor1_;
                        let _e383 = frag_color1_;
                        color1_4 = (_e382 * _e383);
                        let _e385 = color1_4;
                        let _e386 = color0_;
                        let _e388 = color1_4[3u];
                        base = mix(_e385, _e386, vec4(_e388));
                    } else {
                        if override_type_3_7 {
                            let _e391 = sampledColor1_;
                            let _e392 = frag_color1_;
                            color1_5 = (_e391 * _e392);
                            let _e394 = color1_5;
                            let _e396 = color1_5[3u];
                            let _e399 = color0_;
                            base = ((_e394 + vec4(_e396)) * _e399);
                        } else {
                            let _e401 = sampledColor1_;
                            let _e402 = frag_color1_;
                            color1_6 = (_e401 * _e402);
                            let _e404 = color0_;
                            let _e406 = color1_6;
                            let _e408 = (_e404.xyz * _e406.xyz);
                            base[0u] = _e408.x;
                            base[1u] = _e408.y;
                            base[2u] = _e408.z;
                            let _e416 = color0_[3u];
                            let _e418 = color1_6[3u];
                            base[3u] = (_e416 * _e418);
                        }
                    }
                }
            }
        }
    }
    phi_1354_ = override_type_3_8;
    if override_type_3_8 {
        let _e422 = unnamed.worldLightParams;
        phi_1354_ = any((_e422.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e427 = phi_1354_;
    if _e427 {
        let _e430 = unnamed.worldLightParams[1u];
        wetness = clamp(_e430, 0f, 1f);
        let _e434 = unnamed.worldLightParams[2u];
        frost = clamp(_e434, 0f, 1f);
        let _e436 = base;
        luminance = dot(_e436.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e439 = wetness;
        let _e441 = base;
        let _e443 = (_e441.xyz * mix(1f, 0.82f, _e439));
        base[0u] = _e443.x;
        base[1u] = _e443.y;
        base[2u] = _e443.z;
        let _e450 = base;
        let _e452 = luminance;
        let _e454 = luminance;
        let _e456 = luminance;
        let _e458 = frost;
        let _e461 = mix(_e450.xyz, vec3<f32>((_e452 * 0.88f), (_e454 * 0.94f), _e456), vec3((_e458 * 0.55f)));
        base[0u] = _e461.x;
        base[1u] = _e461.y;
        base[2u] = _e461.z;
    }
    let _e470 = unnamed.materialFactors[0u];
    if (_e470 >= 0f) {
        let _e473 = unnamed.materialBaseColor;
        let _e474 = base;
        base = (_e474 * _e473);
    }
    let _e479 = unnamed.packed_indices[2i][3u];
    let _e481 = ((_e479 != 0u) && override_type_3_9);
    phi_1429_ = _e481;
    if _e481 {
        let _e482 = textureDimensions(gtaoMap, 0i);
        phi_1429_ = (vec2<i32>(_e482).x > 8i);
    }
    let _e487 = phi_1429_;
    if _e487 {
        let _e488 = sampledColor0_;
        tint_1 = _e488.xyz;
        if override_type_3_10 {
            let _e490 = sampledColor1_;
            tint_1 = _e490.xyz;
        }
        let _e492 = sampledColor0_;
        baked_1 = _e492.xyz;
        if override_type_3_11 {
            let _e494 = sampledColor1_;
            baked_1 = _e494.xyz;
        }
        let _e496 = gl_FragCoord_1;
        let _e499 = textureLoad(gtaoMap, vec2<i32>(_e496.xy), 0i);
        let _e500 = tint_1;
        param_23 = _e500;
        let _e501 = baked_1;
        param_24 = _e501;
        param_25 = _e499.xy;
        let _e504 = gl_FragCoord_1[3u];
        param_26 = _e504;
        let _e505 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_23), (&param_24), (&param_25), (&param_26));
        let _e506 = base;
        let _e508 = (_e506.xyz * _e505);
        base[0u] = _e508.x;
        base[1u] = _e508.y;
        base[2u] = _e508.z;
    }
    let _e515 = color0_;
    let _e518 = unnamed.emissionRadiance;
    let _e521 = base;
    let _e523 = (_e521.xyz + (_e515.xyz * _e518.xyz));
    base[0u] = _e523.x;
    base[1u] = _e523.y;
    base[2u] = _e523.z;
    let _e530 = wired_advanced_fog_enabled_u0028_();
    if _e530 {
        let _e531 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e531;
        if override_type_3_12 {
            let _e532 = fogAmount;
            let _e534 = base;
            let _e536 = (_e534.xyz * (1f - _e532));
            base[0u] = _e536.x;
            base[1u] = _e536.y;
            base[2u] = _e536.z;
        } else {
            if override_type_3_13 {
                let _e543 = fogAmount;
                let _e545 = base;
                base = (_e545 * (1f - _e543));
            } else {
                if override_type_3_14 {
                    let _e547 = fogAmount;
                    let _e550 = base[3u];
                    base[3u] = (_e550 * (1f - _e547));
                } else {
                    let _e553 = base;
                    let _e556 = unnamed.advancedFogColorDensity;
                    let _e558 = fogAmount;
                    let _e560 = mix(_e553.xyz, _e556.xyz, vec3(_e558));
                    base[0u] = _e560.x;
                    base[1u] = _e560.y;
                    base[2u] = _e560.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e567 = base;
            let _e570 = fog[3u];
            let _e572 = (_e567.xyz * (1f - _e570));
            base[0u] = _e572.x;
            base[1u] = _e572.y;
            base[2u] = _e572.z;
        } else {
            if override_type_3_16 {
                let _e579 = base;
                let _e581 = fog[3u];
                base = (_e579 * (1f - _e581));
            } else {
                if override_type_3_17 {
                    let _e585 = base[3u];
                    let _e587 = fog[3u];
                    base[3u] = (_e585 * (1f - _e587));
                } else {
                    let _e591 = base;
                    let _e592 = fog;
                    let _e594 = fog[3u];
                    base = mix(_e591, _e592, vec4(_e594));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e598 = base[3u];
        if (_e598 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e600 = base;
            let _e602 = base;
            if (dot(_e600.xyz, _e602.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e606 = base;
    out_color = _e606;
    param_27 = 1f;
    let _e607 = base;
    param_28 = _e607;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_27), (&param_28));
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
