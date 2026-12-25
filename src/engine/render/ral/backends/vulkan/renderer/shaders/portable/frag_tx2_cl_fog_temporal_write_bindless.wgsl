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
override override_type_3_12: bool = (lightmap_slot == 3i);
@id(10) override acff: i32 = 0i;
override override_type_3_13: bool = (acff == 1i);
override override_type_3_14: bool = (acff == 2i);
override override_type_3_15: bool = (acff == 3i);
override override_type_3_16: bool = (acff == 1i);
override override_type_3_17: bool = (acff == 2i);
override override_type_3_18: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_19: bool = (discard_mode == 1i);
override override_type_3_20: bool = (discard_mode == 2i);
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
var<private> frag_color2In_1: vec4<f32>;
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

    let _e164 = (*value);
    let _e165 = (*value);
    let _e167 = all((_e164 == _e165));
    phi_97_ = _e167;
    if _e167 {
        let _e168 = (*value);
        phi_97_ = all((abs(_e168) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e173 = phi_97_;
    return _e173;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_82_: bool;

    let _e164 = (*value_1);
    let _e165 = (*value_1);
    let _e167 = all((_e164 == _e165));
    phi_82_ = _e167;
    if _e167 {
        let _e168 = (*value_1);
        phi_82_ = all((abs(_e168) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e173 = phi_82_;
    return _e173;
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
    let _e175 = temporalOutcome_1;
    let _e176 = (_e175 != 1u);
    phi_121_ = _e176;
    if !(_e176) {
        let _e178 = temporalCurrentClip_1;
        param = _e178;
        let _e179 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_121_ = !(_e179);
    }
    let _e182 = phi_121_;
    phi_130_ = _e182;
    if !(_e182) {
        let _e184 = temporalPreviousClip_1;
        param_1 = _e184;
        let _e185 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_130_ = !(_e185);
    }
    let _e188 = phi_130_;
    phi_140_ = _e188;
    if !(_e188) {
        let _e191 = temporalCurrentClip_1[3u];
        phi_140_ = (_e191 <= 0.000001f);
    }
    let _e194 = phi_140_;
    phi_147_ = _e194;
    if !(_e194) {
        let _e197 = temporalPreviousClip_1[3u];
        phi_147_ = (_e197 <= 0.000001f);
    }
    let _e200 = phi_147_;
    if _e200 {
        return;
    }
    let _e201 = temporalCurrentClip_1;
    let _e204 = temporalCurrentClip_1[3u];
    currentNdc = (_e201.xy / vec2(_e204));
    let _e207 = temporalPreviousClip_1;
    let _e210 = temporalPreviousClip_1[3u];
    previousNdc = (_e207.xy / vec2(_e210));
    let _e213 = currentNdc;
    param_2 = _e213;
    let _e214 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e215 = !(_e214);
    phi_176_ = _e215;
    if !(_e215) {
        let _e217 = previousNdc;
        param_3 = _e217;
        let _e218 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_176_ = !(_e218);
    }
    let _e221 = phi_176_;
    if _e221 {
        return;
    }
    let _e222 = currentNdc;
    currentUv = ((_e222 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e225 = previousNdc;
    previousUv = ((_e225 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e228 = currentUv;
    let _e229 = previousUv;
    velocity = (_e228 - _e229);
    let _e231 = velocity;
    param_4 = _e231;
    let _e232 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e232) {
        return;
    }
    let _e234 = velocity;
    out_temporal_velocity = _e234;
    let _e235 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e235, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e166 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e166 + 0.5f));
    let _e171 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e173 = fogType;
    let _e176 = fogType;
    return (((_e171 > 0.5f) && (_e173 >= 1i)) && (_e176 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e166 = wired_advanced_fog_enabled_u0028_();
    if !(_e166) {
        return 0f;
    }
    let _e169 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e169, 0.000001f));
    let _e174 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e174 + 0.5f));
    let _e177 = fogType_1;
    if (_e177 == 1i) {
        let _e181 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e181 <= 0f) {
            return 0f;
        }
        let _e183 = viewDepth;
        let _e186 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e183 / _e186), 0f, 1f);
    }
    let _e191 = unnamed.advancedFogColorDensity[3u];
    let _e193 = viewDepth;
    opticalDepth = (max(_e191, 0f) * _e193);
    let _e195 = fogType_1;
    if (_e195 == 2i) {
        let _e197 = opticalDepth;
        return clamp((1f - exp(-(_e197))), 0f, 1f);
    }
    let _e202 = opticalDepth;
    let _e203 = opticalDepth;
    return clamp((1f - exp(-((_e202 * _e203)))), 0f, 1f);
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

    let _e176 = (*hist)[1u];
    let _e177 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e176 * _e177) - 1f))));
    let _e184 = (*hist)[0u];
    raw = clamp(_e184, 0f, 1f);
    let _e186 = raw;
    let _e187 = raw;
    let _e191 = confidence;
    v = mix(1f, (_e186 * (0.35f + (0.65f * _e187))), _e191);
    let _e193 = (*tint);
    c = clamp(_e193, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e195 = c;
    let _e198 = v;
    let _e200 = c;
    let _e204 = v;
    let _e206 = c;
    let _e210 = v;
    bounce = (((((((((_e195 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e198) - (_e200 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e204) + (_e206 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e210);
    let _e212 = (*baked);
    light = dot(_e212, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e214 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e214)));
    let _e218 = weight;
    let _e220 = v;
    let _e222 = v;
    gain = (1f - (((0.72f * _e218) * _e220) * (1f - _e222)));
    let _e226 = gain;
    let _e227 = bounce;
    let _e228 = v;
    let _e231 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e227, vec3(_e228), vec3<f32>(1f, 1f, 1f)), vec3(_e231)) * _e226);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e166 = (*rgb);
    let _e169 = unnamed.worldLightParams[0u];
    boosted = (_e166 * _e169);
    let _e172 = boosted[0u];
    let _e174 = boosted[1u];
    let _e176 = boosted[2u];
    peak = max(_e172, max(_e174, _e176));
    let _e179 = peak;
    if (_e179 > 1f) {
        let _e181 = peak;
        let _e182 = boosted;
        boosted = (_e182 / vec3(_e181));
    }
    let _e185 = boosted;
    return _e185;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e167 = (*c_1);
    (*c_1) = max(_e167, vec3<f32>(0f, 0f, 0f));
    let _e169 = (*c_1);
    cutoff = (_e169 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e171 = (*c_1);
    lo = (_e171 / vec3(12.92f));
    let _e174 = (*c_1);
    hi = pow(((_e174 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e179 = hi;
    let _e180 = lo;
    let _e181 = cutoff;
    return mix(_e179, _e180, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e181));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e169 = (*role);
    let _e171 = (*role);
    let _e176 = unnamed.packed_indices[(_e169 / 4u)][(_e171 % 4u)];
    let _e179 = (*role);
    let _e181 = (*role);
    let _e186 = unnamed.packed_indices[(_e179 / 4u)][(_e181 % 4u)];
    let _e191 = (*uv);
    let _e192 = textureSample(wired_bindless_images[(_e176 & 4095u)], wired_bindless_samplers[((_e186 >> bitcast<u32>(12i)) & 255u)], _e191);
    c_2 = _e192;
    let _e193 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e193))) == 0i) {
        let _e198 = c_2;
        param_5 = _e198.xyz;
        let _e200 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e200.x;
        c_2[1u] = _e200.y;
        c_2[2u] = _e200.z;
    }
    let _e207 = (*slot);
    if (lightmap_slot == (_e207 + 1i)) {
        let _e210 = c_2;
        param_6 = _e210.xyz;
        let _e212 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e212.x;
        c_2[1u] = _e212.y;
        c_2[2u] = _e212.z;
    }
    let _e219 = c_2;
    return _e219;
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

    let _e231 = (*lower);
    lo_1 = _e231.xyz;
    let _e233 = (*upper);
    hi_1 = _e233.xyz;
    let _e235 = (*ray);
    let _e238 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e235)) / max(abs(_e238), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e242 = lo_1;
    let _e243 = (*eye);
    let _e245 = inv;
    a = ((_e242 - _e243) * _e245);
    let _e247 = hi_1;
    let _e248 = (*eye);
    let _e250 = inv;
    b = ((_e247 - _e248) * _e250);
    let _e252 = a;
    let _e253 = b;
    nearT = min(_e252, _e253);
    let _e255 = a;
    let _e256 = b;
    farT = max(_e255, _e256);
    let _e259 = nearT[0u];
    let _e261 = nearT[1u];
    let _e263 = nearT[2u];
    enter = max(0f, max(_e259, max(_e261, _e263)));
    let _e268 = farT[0u];
    let _e270 = farT[1u];
    let _e272 = farT[2u];
    leave = min(1f, min(_e268, min(_e270, _e272)));
    let _e276 = leave;
    let _e277 = enter;
    if (_e276 <= _e277) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e280 = (*lower)[3u];
    let _e282 = scale;
    p = floor((vec4(_e280) / _e282));
    let _e286 = (*upper)[3u];
    let _e288 = scale;
    q = floor((vec4(_e286) / _e288));
    let _e291 = p;
    let _e292 = p;
    p = ((_e291 - (floor((_e292 / vec4(64f))) * 64f)) / vec4(63f));
    let _e300 = q;
    let _e301 = q;
    q = ((_e300 - (floor((_e301 / vec4(64f))) * 64f)) / vec4(63f));
    let _e309 = hi_1;
    let _e310 = lo_1;
    extent = ((_e309 - _e310) + vec3<f32>(0f, 0f, 128f));
    let _e313 = lo_1;
    let _e314 = p;
    let _e316 = extent;
    lightA = (_e313 + (_e314.xyz * _e316));
    let _e319 = lo_1;
    let _e320 = q;
    let _e322 = extent;
    lightB = (_e319 + (_e320.xyz * _e322));
    let _e326 = hi_1[2u];
    let _e328 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e326 - _e328) * 0.4f)));
    let _e333 = (*ray);
    distanceToSurface = max(length(_e333), 0.0001f);
    let _e336 = (*ray);
    let _e337 = distanceToSurface;
    direction = (_e336 / vec3(_e337));
    let _e340 = leave;
    let _e341 = enter;
    strideT = ((_e340 - _e341) * 0.25f);
    let _e344 = distanceToSurface;
    let _e345 = strideT;
    let _e347 = (*extinction);
    stepStops = ((_e344 * _e345) * _e347);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e349 = lo_1;
    let _e350 = (*lamp);
    let _e353 = (*lamp)[3u];
    gridLo = max(_e349, (_e350.xyz - vec3(_e353)));
    let _e357 = hi_1;
    let _e358 = (*lamp);
    let _e361 = (*lamp)[3u];
    gridHi = min(_e357, (_e358.xyz + vec3(_e361)));
    let _e365 = gridHi;
    let _e366 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e365 - _e366), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e370 = i;
        if (_e370 < 4i) {
            let _e372 = (*eye);
            let _e373 = (*ray);
            let _e374 = enter;
            let _e375 = i;
            let _e378 = strideT;
            pos = (_e372 + (_e373 * (_e374 + ((f32(_e375) + 0.5f) * _e378))));
            let _e384 = hi_1[2u];
            let _e386 = pos[2u];
            height = max((_e384 - _e386), 0f);
            let _e389 = pos;
            fold = sin(dot(_e389, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e392 = fold;
            let _e393 = pos;
            let _e395 = fold;
            strata = (_e392 * sin((dot(_e393, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e395)));
            let _e399 = height;
            let _e400 = strata;
            layer = max(0f, (_e399 * (1f + (0.32f * _e400))));
            let _e405 = edge;
            let _e406 = layer;
            let _e408 = height;
            let _e414 = strata;
            density = ((smoothstep(0f, _e405, _e406) * (0.78f + (0.42f * min((_e408 / 64f), 1f)))) * (1f + (0.22f * _e414)));
            let _e418 = transmission;
            let _e419 = stepStops;
            let _e421 = density;
            nextT = (_e418 * exp2((-(_e419) * _e421)));
            let _e425 = lightA;
            let _e426 = pos;
            da = (_e425 - _e426);
            let _e428 = lightB;
            let _e429 = pos;
            db = (_e428 - _e429);
            let _e431 = da;
            let _e432 = da;
            fallA = (16384f / (16384f + dot(_e431, _e432)));
            let _e436 = db;
            let _e437 = db;
            fallB = (16384f / (16384f + dot(_e436, _e437)));
            let _e442 = p[3u];
            let _e443 = fallA;
            let _e445 = direction;
            let _e446 = da;
            let _e449 = fallA;
            let _e456 = q[3u];
            let _e457 = fallB;
            let _e459 = direction;
            let _e460 = db;
            let _e463 = fallB;
            direct = (((_e442 * _e443) * (1f + (((0.65f * dot(_e445, _e446)) * sqrt(_e449)) / 128f))) + ((_e456 * _e457) * (1f + (((0.65f * dot(_e459, _e460)) * sqrt(_e463)) / 128f))));
            let _e471 = p[3u];
            let _e473 = q[3u];
            let _e477 = direct;
            source = ((1f - (0.12f * max(_e471, _e473))) + (1.1f * _e477));
            let _e480 = transmission;
            let _e481 = nextT;
            let _e483 = source;
            let _e485 = scatter;
            scatter = (_e485 + ((_e480 - _e481) * _e483));
            let _e487 = (*lamp);
            let _e489 = pos;
            toLamp = (_e487.xyz - _e489);
            let _e491 = toLamp;
            let _e492 = toLamp;
            d2_ = dot(_e491, _e492);
            let _e495 = (*lamp)[3u];
            let _e496 = (_e495 > 0f);
            phi_797_ = _e496;
            if _e496 {
                let _e497 = d2_;
                let _e499 = (*lamp)[3u];
                let _e501 = (*lamp)[3u];
                phi_797_ = (_e497 < (_e499 * _e501));
            }
            let _e505 = phi_797_;
            if _e505 {
                let _e506 = pos;
                let _e507 = gridLo;
                let _e509 = gridScale;
                uv_1 = clamp((((_e506 - _e507) * _e509) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e513 = uv_1;
                cell = min(floor(_e513), vec3<f32>(6f, 6f, 1f));
                let _e516 = uv_1;
                let _e517 = cell;
                w = (_e516 - _e517);
                let _e520 = cell[0u];
                x = i32(_e520);
                let _e522 = x;
                if (_e522 < 4i) {
                    let _e524 = x;
                    let _e527 = (*maskA)[(_e524 & 3i)];
                    local = _e527;
                } else {
                    let _e528 = x;
                    let _e531 = (*maskB)[(_e528 & 3i)];
                    local = _e531;
                }
                let _e532 = local;
                a0_ = _e532;
                let _e533 = x;
                if (_e533 < 3i) {
                    let _e535 = x;
                    let _e539 = (*maskA)[((_e535 + 1i) & 3i)];
                    local_1 = _e539;
                } else {
                    let _e540 = x;
                    let _e544 = (*maskB)[((_e540 + 1i) & 3i)];
                    local_1 = _e544;
                }
                let _e545 = local_1;
                a1_ = _e545;
                let _e546 = a0_;
                let _e547 = a1_;
                let _e548 = a0_;
                let _e549 = a1_;
                let _e552 = cell[1u];
                let _e555 = cell[2u];
                packedBits = ((vec4<f32>(_e546, _e547, _e548, _e549) * exp2((-(_e552) - (8f * _e555)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e561 = packedBits;
                bits = floor(_e561);
                let _e563 = bits;
                shifted = floor((_e563 * 0.5f));
                let _e566 = bits;
                let _e567 = shifted;
                let _e570 = shifted;
                let _e571 = shifted;
                let _e577 = w[1u];
                vis = mix((_e566 - (_e567 * 2f)), (_e570 - (floor((_e571 * 0.5f)) * 2f)), vec4(_e577));
                let _e580 = vis;
                let _e582 = vis;
                let _e585 = w[0u];
                slices = mix(_e580.xz, _e582.yw, vec2(_e585));
                let _e589 = slices[0u];
                let _e591 = slices[1u];
                let _e593 = w[2u];
                visibility = mix(_e589, _e591, _e593);
                let _e595 = d2_;
                let _e597 = (*lamp)[3u];
                let _e599 = (*lamp)[3u];
                radial = (1f - (_e595 / (_e597 * _e599)));
                let _e603 = direction;
                let _e604 = toLamp;
                let _e606 = d2_;
                mu = (dot(_e603, _e604) / sqrt((_e606 + 64f)));
                let _e610 = mu;
                denom = (1.2025f - (0.9f * _e610));
                let _e613 = denom;
                let _e614 = denom;
                phase = (0.7975f / (_e613 * sqrt(_e614)));
                let _e618 = transmission;
                let _e619 = nextT;
                let _e621 = visibility;
                let _e623 = radial;
                let _e625 = radial;
                let _e627 = phase;
                let _e629 = shaft;
                shaft = (_e629 + (((((_e618 - _e619) * _e621) * _e623) * _e625) * _e627));
            }
            let _e631 = nextT;
            transmission = _e631;
            continue;
        } else {
            break;
        }
        continuing {
            let _e632 = i;
            i = (_e632 + 1i);
        }
    }
    let _e634 = transmission;
    let _e635 = scatter;
    let _e636 = shaft;
    return vec3<f32>(_e634, _e635, _e636);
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
    var frag_color2_: vec4<f32>;
    var param_17: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var sampledColor1_: vec4<f32>;
    var param_21: u32;
    var param_22: vec2<f32>;
    var param_23: i32;
    var sampledColor2_: vec4<f32>;
    var param_24: u32;
    var param_25: vec2<f32>;
    var param_26: i32;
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_27: vec3<f32>;
    var param_28: vec3<f32>;
    var param_29: vec2<f32>;
    var param_30: f32;
    var fogAmount: f32;
    var param_31: f32;
    var param_32: vec4<f32>;
    var phi_1450_: bool;
    var phi_1525_: bool;

    let _e222 = unnamed.fogEyeT[3u];
    if (_e222 > 0f) {
        let _e224 = fog_tex_coord_1;
        let _e226 = unnamed.fogEyeT;
        let _e230 = unnamed.fogEyeT;
        param_7 = _e230.xyz;
        param_8 = (_e224 - _e226.xyz);
        let _e233 = unnamed.fogDistanceVector;
        param_9 = _e233;
        let _e235 = unnamed.fogDepthVector;
        param_10 = _e235;
        let _e238 = unnamed.fogEyeT[3u];
        param_11 = _e238;
        let _e240 = unnamed.fogLamp;
        param_12 = _e240;
        let _e242 = unnamed.fogMaskA;
        param_13 = _e242;
        let _e244 = unnamed.fogMaskB;
        param_14 = _e244;
        let _e245 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e245;
        let _e247 = transfer[0u];
        opacity = (1f - _e247);
        let _e250 = unnamed.fogColor;
        let _e253 = transfer[1u];
        let _e256 = unnamed.fogRgb;
        let _e259 = transfer[2u];
        let _e262 = opacity;
        let _e265 = (((_e250.xyz * _e253) + (_e256.xyz * _e259)) / vec3(max(_e262, 0.000001f)));
        let _e266 = opacity;
        let _e269 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e265.x, _e265.y, _e265.z, (_e266 * _e269));
    } else {
        let _e278 = unnamed.packed_indices[0i][3u];
        let _e284 = unnamed.packed_indices[0i][3u];
        let _e289 = fog_tex_coord_1;
        let _e291 = textureSample(wired_bindless_images[(_e278 & 4095u)], wired_bindless_samplers[((_e284 >> bitcast<u32>(12i)) & 255u)], _e289.xy);
        let _e293 = unnamed.fogColor;
        fog = (_e291 * _e293);
    }
    let _e295 = frag_color0In_1;
    param_15 = _e295.xyz;
    let _e297 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e299 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e297.x, _e297.y, _e297.z, _e299);
    let _e304 = frag_color1In_1;
    param_16 = _e304.xyz;
    let _e306 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e308 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e306.x, _e306.y, _e306.z, _e308);
    let _e313 = frag_color2In_1;
    param_17 = _e313.xyz;
    let _e315 = sRGBToLinear_u0028_vf3_u003b((&param_17));
    let _e317 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e315.x, _e315.y, _e315.z, _e317);
    param_18 = 0u;
    let _e322 = frag_tex_coord0_1;
    param_19 = _e322;
    param_20 = 0i;
    let _e323 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e323;
    param_21 = 1u;
    let _e324 = frag_tex_coord1_1;
    param_22 = _e324;
    param_23 = 1i;
    let _e325 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e325;
    param_24 = 2u;
    let _e326 = frag_tex_coord2_1;
    param_25 = _e326;
    param_26 = 2i;
    let _e327 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_24), (&param_25), (&param_26));
    sampledColor2_ = _e327;
    let _e328 = sampledColor0_;
    let _e329 = frag_color0_;
    color0_ = (_e328 * _e329);
    if override_type_3_2 {
        let _e331 = sampledColor1_;
        let _e332 = frag_color1_;
        color1_ = (_e331 * _e332);
        let _e334 = sampledColor2_;
        let _e335 = frag_color2_;
        color2_ = (_e334 * _e335);
        let _e337 = color0_;
        let _e339 = color1_;
        let _e342 = color2_;
        let _e344 = ((_e337.xyz + _e339.xyz) + _e342.xyz);
        let _e346 = color0_[3u];
        let _e348 = color1_[3u];
        let _e351 = color2_[3u];
        base = vec4<f32>(_e344.x, _e344.y, _e344.z, ((_e346 * _e348) * _e351));
    } else {
        if override_type_3_3 {
            let _e357 = sampledColor1_;
            let _e358 = frag_color1_;
            color1_1 = (_e357 * _e358);
            let _e360 = sampledColor2_;
            let _e361 = frag_color2_;
            color2_1 = (_e360 * _e361);
            let _e364 = color0_[3u];
            let _e365 = color0_;
            color0_ = (_e365 * _e364);
            let _e368 = color1_1[3u];
            let _e369 = color1_1;
            color1_1 = (_e369 * _e368);
            let _e372 = color2_1[3u];
            let _e373 = color2_1;
            color2_1 = (_e373 * _e372);
            let _e375 = color0_;
            let _e377 = color1_1;
            let _e380 = color2_1;
            let _e382 = ((_e375.xyz + _e377.xyz) + _e380.xyz);
            let _e384 = color0_[3u];
            let _e386 = color1_1[3u];
            let _e389 = color2_1[3u];
            base = vec4<f32>(_e382.x, _e382.y, _e382.z, ((_e384 * _e386) * _e389));
        } else {
            if override_type_3_4 {
                let _e395 = sampledColor1_;
                let _e396 = frag_color1_;
                color1_2 = (_e395 * _e396);
                let _e398 = sampledColor2_;
                let _e399 = frag_color2_;
                color2_2 = (_e398 * _e399);
                let _e402 = color0_[3u];
                let _e404 = color0_;
                color0_ = (_e404 * (1f - _e402));
                let _e407 = color1_2[3u];
                let _e409 = color1_2;
                color1_2 = (_e409 * (1f - _e407));
                let _e412 = color2_2[3u];
                let _e414 = color2_2;
                color2_2 = (_e414 * (1f - _e412));
                let _e416 = color0_;
                let _e418 = color1_2;
                let _e421 = color2_2;
                let _e423 = ((_e416.xyz + _e418.xyz) + _e421.xyz);
                let _e425 = color0_[3u];
                let _e427 = color1_2[3u];
                let _e430 = color2_2[3u];
                base = vec4<f32>(_e423.x, _e423.y, _e423.z, ((_e425 * _e427) * _e430));
            } else {
                if override_type_3_5 {
                    let _e436 = sampledColor1_;
                    let _e437 = frag_color1_;
                    color1_3 = (_e436 * _e437);
                    let _e439 = sampledColor2_;
                    let _e440 = frag_color2_;
                    color2_3 = (_e439 * _e440);
                    let _e442 = color0_;
                    let _e443 = color1_3;
                    let _e445 = color1_3[3u];
                    let _e448 = color2_3;
                    let _e450 = color2_3[3u];
                    base = mix(mix(_e442, _e443, vec4(_e445)), _e448, vec4(_e450));
                } else {
                    if override_type_3_6 {
                        let _e453 = sampledColor1_;
                        let _e454 = frag_color1_;
                        color1_4 = (_e453 * _e454);
                        let _e456 = sampledColor2_;
                        let _e457 = frag_color2_;
                        color2_4 = (_e456 * _e457);
                        let _e459 = color2_4;
                        let _e460 = color1_4;
                        let _e461 = color0_;
                        let _e463 = color1_4[3u];
                        let _e467 = color2_4[3u];
                        base = mix(_e459, mix(_e460, _e461, vec4(_e463)), vec4(_e467));
                    } else {
                        if override_type_3_7 {
                            let _e470 = sampledColor1_;
                            let _e471 = frag_color1_;
                            color1_5 = (_e470 * _e471);
                            let _e473 = sampledColor2_;
                            let _e474 = frag_color2_;
                            color2_5 = (_e473 * _e474);
                            let _e476 = color2_5;
                            let _e478 = color2_5[3u];
                            let _e481 = color1_5;
                            let _e483 = color1_5[3u];
                            let _e487 = color0_;
                            base = (((_e476 + vec4(_e478)) * (_e481 + vec4(_e483))) * _e487);
                        } else {
                            let _e489 = sampledColor1_;
                            let _e490 = frag_color1_;
                            color1_6 = (_e489 * _e490);
                            let _e492 = sampledColor2_;
                            let _e493 = frag_color2_;
                            color2_6 = (_e492 * _e493);
                            let _e495 = color0_;
                            let _e497 = color1_6;
                            let _e500 = color2_6;
                            let _e502 = ((_e495.xyz * _e497.xyz) * _e500.xyz);
                            base[0u] = _e502.x;
                            base[1u] = _e502.y;
                            base[2u] = _e502.z;
                            let _e510 = color0_[3u];
                            let _e512 = color1_6[3u];
                            let _e515 = color2_6[3u];
                            base[3u] = ((_e510 * _e512) * _e515);
                        }
                    }
                }
            }
        }
    }
    phi_1450_ = override_type_3_8;
    if override_type_3_8 {
        let _e519 = unnamed.worldLightParams;
        phi_1450_ = any((_e519.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e524 = phi_1450_;
    if _e524 {
        let _e527 = unnamed.worldLightParams[1u];
        wetness = clamp(_e527, 0f, 1f);
        let _e531 = unnamed.worldLightParams[2u];
        frost = clamp(_e531, 0f, 1f);
        let _e533 = base;
        luminance = dot(_e533.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e536 = wetness;
        let _e538 = base;
        let _e540 = (_e538.xyz * mix(1f, 0.82f, _e536));
        base[0u] = _e540.x;
        base[1u] = _e540.y;
        base[2u] = _e540.z;
        let _e547 = base;
        let _e549 = luminance;
        let _e551 = luminance;
        let _e553 = luminance;
        let _e555 = frost;
        let _e558 = mix(_e547.xyz, vec3<f32>((_e549 * 0.88f), (_e551 * 0.94f), _e553), vec3((_e555 * 0.55f)));
        base[0u] = _e558.x;
        base[1u] = _e558.y;
        base[2u] = _e558.z;
    }
    let _e567 = unnamed.materialFactors[0u];
    if (_e567 >= 0f) {
        let _e570 = unnamed.materialBaseColor;
        let _e571 = base;
        base = (_e571 * _e570);
    }
    let _e576 = unnamed.packed_indices[2i][3u];
    let _e578 = ((_e576 != 0u) && override_type_3_9);
    phi_1525_ = _e578;
    if _e578 {
        let _e579 = textureDimensions(gtaoMap, 0i);
        phi_1525_ = (vec2<i32>(_e579).x > 8i);
    }
    let _e584 = phi_1525_;
    if _e584 {
        let _e585 = sampledColor0_;
        tint_1 = _e585.xyz;
        if override_type_3_10 {
            let _e587 = sampledColor1_;
            tint_1 = _e587.xyz;
        }
        let _e589 = sampledColor0_;
        baked_1 = _e589.xyz;
        if override_type_3_11 {
            let _e591 = sampledColor1_;
            baked_1 = _e591.xyz;
        }
        if override_type_3_12 {
            let _e593 = sampledColor2_;
            baked_1 = _e593.xyz;
        }
        let _e595 = gl_FragCoord_1;
        let _e598 = textureLoad(gtaoMap, vec2<i32>(_e595.xy), 0i);
        let _e599 = tint_1;
        param_27 = _e599;
        let _e600 = baked_1;
        param_28 = _e600;
        param_29 = _e598.xy;
        let _e603 = gl_FragCoord_1[3u];
        param_30 = _e603;
        let _e604 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_27), (&param_28), (&param_29), (&param_30));
        let _e605 = base;
        let _e607 = (_e605.xyz * _e604);
        base[0u] = _e607.x;
        base[1u] = _e607.y;
        base[2u] = _e607.z;
    }
    let _e614 = color0_;
    let _e617 = unnamed.emissionRadiance;
    let _e620 = base;
    let _e622 = (_e620.xyz + (_e614.xyz * _e617.xyz));
    base[0u] = _e622.x;
    base[1u] = _e622.y;
    base[2u] = _e622.z;
    let _e629 = wired_advanced_fog_enabled_u0028_();
    if _e629 {
        let _e630 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e630;
        if override_type_3_13 {
            let _e631 = fogAmount;
            let _e633 = base;
            let _e635 = (_e633.xyz * (1f - _e631));
            base[0u] = _e635.x;
            base[1u] = _e635.y;
            base[2u] = _e635.z;
        } else {
            if override_type_3_14 {
                let _e642 = fogAmount;
                let _e644 = base;
                base = (_e644 * (1f - _e642));
            } else {
                if override_type_3_15 {
                    let _e646 = fogAmount;
                    let _e649 = base[3u];
                    base[3u] = (_e649 * (1f - _e646));
                } else {
                    let _e652 = base;
                    let _e655 = unnamed.advancedFogColorDensity;
                    let _e657 = fogAmount;
                    let _e659 = mix(_e652.xyz, _e655.xyz, vec3(_e657));
                    base[0u] = _e659.x;
                    base[1u] = _e659.y;
                    base[2u] = _e659.z;
                }
            }
        }
    } else {
        if override_type_3_16 {
            let _e666 = base;
            let _e669 = fog[3u];
            let _e671 = (_e666.xyz * (1f - _e669));
            base[0u] = _e671.x;
            base[1u] = _e671.y;
            base[2u] = _e671.z;
        } else {
            if override_type_3_17 {
                let _e678 = base;
                let _e680 = fog[3u];
                base = (_e678 * (1f - _e680));
            } else {
                if override_type_3_18 {
                    let _e684 = base[3u];
                    let _e686 = fog[3u];
                    base[3u] = (_e684 * (1f - _e686));
                } else {
                    let _e690 = base;
                    let _e691 = fog;
                    let _e693 = fog[3u];
                    base = mix(_e690, _e691, vec4(_e693));
                }
            }
        }
    }
    if override_type_3_19 {
        let _e697 = base[3u];
        if (_e697 == 0f) {
            discard;
        }
    } else {
        if override_type_3_20 {
            let _e699 = base;
            let _e701 = base;
            if (dot(_e699.xyz, _e701.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e705 = base;
    out_color = _e705;
    param_31 = 1f;
    let _e706 = base;
    param_32 = _e706;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_31), (&param_32));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e25 = out_temporal_velocity;
    let _e26 = out_temporal_validity;
    let _e27 = out_color;
    return FragmentOutput(_e25, _e26, _e27);
}
