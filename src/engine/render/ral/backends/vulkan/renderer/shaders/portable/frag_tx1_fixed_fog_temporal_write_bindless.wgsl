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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_97_: bool;

    let _e155 = (*value);
    let _e156 = (*value);
    let _e158 = all((_e155 == _e156));
    phi_97_ = _e158;
    if _e158 {
        let _e159 = (*value);
        phi_97_ = all((abs(_e159) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e164 = phi_97_;
    return _e164;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_82_: bool;

    let _e155 = (*value_1);
    let _e156 = (*value_1);
    let _e158 = all((_e155 == _e156));
    phi_82_ = _e158;
    if _e158 {
        let _e159 = (*value_1);
        phi_82_ = all((abs(_e159) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e164 = phi_82_;
    return _e164;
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
    let _e166 = temporalOutcome_1;
    let _e167 = (_e166 != 1u);
    phi_121_ = _e167;
    if !(_e167) {
        let _e169 = temporalCurrentClip_1;
        param = _e169;
        let _e170 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_121_ = !(_e170);
    }
    let _e173 = phi_121_;
    phi_130_ = _e173;
    if !(_e173) {
        let _e175 = temporalPreviousClip_1;
        param_1 = _e175;
        let _e176 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_130_ = !(_e176);
    }
    let _e179 = phi_130_;
    phi_140_ = _e179;
    if !(_e179) {
        let _e182 = temporalCurrentClip_1[3u];
        phi_140_ = (_e182 <= 0.000001f);
    }
    let _e185 = phi_140_;
    phi_147_ = _e185;
    if !(_e185) {
        let _e188 = temporalPreviousClip_1[3u];
        phi_147_ = (_e188 <= 0.000001f);
    }
    let _e191 = phi_147_;
    if _e191 {
        return;
    }
    let _e192 = temporalCurrentClip_1;
    let _e195 = temporalCurrentClip_1[3u];
    currentNdc = (_e192.xy / vec2(_e195));
    let _e198 = temporalPreviousClip_1;
    let _e201 = temporalPreviousClip_1[3u];
    previousNdc = (_e198.xy / vec2(_e201));
    let _e204 = currentNdc;
    param_2 = _e204;
    let _e205 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e206 = !(_e205);
    phi_176_ = _e206;
    if !(_e206) {
        let _e208 = previousNdc;
        param_3 = _e208;
        let _e209 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_176_ = !(_e209);
    }
    let _e212 = phi_176_;
    if _e212 {
        return;
    }
    let _e213 = currentNdc;
    currentUv = ((_e213 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e216 = previousNdc;
    previousUv = ((_e216 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e219 = currentUv;
    let _e220 = previousUv;
    velocity = (_e219 - _e220);
    let _e222 = velocity;
    param_4 = _e222;
    let _e223 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e223) {
        return;
    }
    let _e225 = velocity;
    out_temporal_velocity = _e225;
    let _e226 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e226, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e157 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e157 + 0.5f));
    let _e162 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e164 = fogType;
    let _e167 = fogType;
    return (((_e162 > 0.5f) && (_e164 >= 1i)) && (_e167 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e157 = wired_advanced_fog_enabled_u0028_();
    if !(_e157) {
        return 0f;
    }
    let _e160 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e160, 0.000001f));
    let _e165 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e165 + 0.5f));
    let _e168 = fogType_1;
    if (_e168 == 1i) {
        let _e172 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e172 <= 0f) {
            return 0f;
        }
        let _e174 = viewDepth;
        let _e177 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e174 / _e177), 0f, 1f);
    }
    let _e182 = unnamed.advancedFogColorDensity[3u];
    let _e184 = viewDepth;
    opticalDepth = (max(_e182, 0f) * _e184);
    let _e186 = fogType_1;
    if (_e186 == 2i) {
        let _e188 = opticalDepth;
        return clamp((1f - exp(-(_e188))), 0f, 1f);
    }
    let _e193 = opticalDepth;
    let _e194 = opticalDepth;
    return clamp((1f - exp(-((_e193 * _e194)))), 0f, 1f);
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

    let _e167 = (*hist)[1u];
    let _e168 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e167 * _e168) - 1f))));
    let _e175 = (*hist)[0u];
    raw = clamp(_e175, 0f, 1f);
    let _e177 = raw;
    let _e178 = raw;
    let _e182 = confidence;
    v = mix(1f, (_e177 * (0.35f + (0.65f * _e178))), _e182);
    let _e184 = (*tint);
    c = clamp(_e184, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e186 = c;
    let _e189 = v;
    let _e191 = c;
    let _e195 = v;
    let _e197 = c;
    let _e201 = v;
    bounce = (((((((((_e186 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e189) - (_e191 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e195) + (_e197 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e201);
    let _e203 = (*baked);
    light = dot(_e203, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e205 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e205)));
    let _e209 = weight;
    let _e211 = v;
    let _e213 = v;
    gain = (1f - (((0.72f * _e209) * _e211) * (1f - _e213)));
    let _e217 = gain;
    let _e218 = bounce;
    let _e219 = v;
    let _e222 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e218, vec3(_e219), vec3<f32>(1f, 1f, 1f)), vec3(_e222)) * _e217);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e157 = (*rgb);
    let _e160 = unnamed.worldLightParams[0u];
    boosted = (_e157 * _e160);
    let _e163 = boosted[0u];
    let _e165 = boosted[1u];
    let _e167 = boosted[2u];
    peak = max(_e163, max(_e165, _e167));
    let _e170 = peak;
    if (_e170 > 1f) {
        let _e172 = peak;
        let _e173 = boosted;
        boosted = (_e173 / vec3(_e172));
    }
    let _e176 = boosted;
    return _e176;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e158 = (*c_1);
    (*c_1) = max(_e158, vec3<f32>(0f, 0f, 0f));
    let _e160 = (*c_1);
    cutoff = (_e160 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e162 = (*c_1);
    lo = (_e162 / vec3(12.92f));
    let _e165 = (*c_1);
    hi = pow(((_e165 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e170 = hi;
    let _e171 = lo;
    let _e172 = cutoff;
    return mix(_e170, _e171, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e172));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e160 = (*role);
    let _e162 = (*role);
    let _e167 = unnamed.packed_indices[(_e160 / 4u)][(_e162 % 4u)];
    let _e170 = (*role);
    let _e172 = (*role);
    let _e177 = unnamed.packed_indices[(_e170 / 4u)][(_e172 % 4u)];
    let _e182 = (*uv);
    let _e183 = textureSample(wired_bindless_images[(_e167 & 4095u)], wired_bindless_samplers[((_e177 >> bitcast<u32>(12i)) & 255u)], _e182);
    c_2 = _e183;
    let _e184 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e184))) == 0i) {
        let _e189 = c_2;
        param_5 = _e189.xyz;
        let _e191 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e191.x;
        c_2[1u] = _e191.y;
        c_2[2u] = _e191.z;
    }
    let _e198 = (*slot);
    if (lightmap_slot == (_e198 + 1i)) {
        let _e201 = c_2;
        param_6 = _e201.xyz;
        let _e203 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e203.x;
        c_2[1u] = _e203.y;
        c_2[2u] = _e203.z;
    }
    let _e210 = c_2;
    return _e210;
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

    let _e222 = (*lower);
    lo_1 = _e222.xyz;
    let _e224 = (*upper);
    hi_1 = _e224.xyz;
    let _e226 = (*ray);
    let _e229 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e226)) / max(abs(_e229), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e233 = lo_1;
    let _e234 = (*eye);
    let _e236 = inv;
    a = ((_e233 - _e234) * _e236);
    let _e238 = hi_1;
    let _e239 = (*eye);
    let _e241 = inv;
    b = ((_e238 - _e239) * _e241);
    let _e243 = a;
    let _e244 = b;
    nearT = min(_e243, _e244);
    let _e246 = a;
    let _e247 = b;
    farT = max(_e246, _e247);
    let _e250 = nearT[0u];
    let _e252 = nearT[1u];
    let _e254 = nearT[2u];
    enter = max(0f, max(_e250, max(_e252, _e254)));
    let _e259 = farT[0u];
    let _e261 = farT[1u];
    let _e263 = farT[2u];
    leave = min(1f, min(_e259, min(_e261, _e263)));
    let _e267 = leave;
    let _e268 = enter;
    if (_e267 <= _e268) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e271 = (*lower)[3u];
    let _e273 = scale;
    p = floor((vec4(_e271) / _e273));
    let _e277 = (*upper)[3u];
    let _e279 = scale;
    q = floor((vec4(_e277) / _e279));
    let _e282 = p;
    let _e283 = p;
    p = ((_e282 - (floor((_e283 / vec4(64f))) * 64f)) / vec4(63f));
    let _e291 = q;
    let _e292 = q;
    q = ((_e291 - (floor((_e292 / vec4(64f))) * 64f)) / vec4(63f));
    let _e300 = hi_1;
    let _e301 = lo_1;
    extent = ((_e300 - _e301) + vec3<f32>(0f, 0f, 128f));
    let _e304 = lo_1;
    let _e305 = p;
    let _e307 = extent;
    lightA = (_e304 + (_e305.xyz * _e307));
    let _e310 = lo_1;
    let _e311 = q;
    let _e313 = extent;
    lightB = (_e310 + (_e311.xyz * _e313));
    let _e317 = hi_1[2u];
    let _e319 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e317 - _e319) * 0.4f)));
    let _e324 = (*ray);
    distanceToSurface = max(length(_e324), 0.0001f);
    let _e327 = (*ray);
    let _e328 = distanceToSurface;
    direction = (_e327 / vec3(_e328));
    let _e331 = leave;
    let _e332 = enter;
    strideT = ((_e331 - _e332) * 0.25f);
    let _e335 = distanceToSurface;
    let _e336 = strideT;
    let _e338 = (*extinction);
    stepStops = ((_e335 * _e336) * _e338);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e340 = lo_1;
    let _e341 = (*lamp);
    let _e344 = (*lamp)[3u];
    gridLo = max(_e340, (_e341.xyz - vec3(_e344)));
    let _e348 = hi_1;
    let _e349 = (*lamp);
    let _e352 = (*lamp)[3u];
    gridHi = min(_e348, (_e349.xyz + vec3(_e352)));
    let _e356 = gridHi;
    let _e357 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e356 - _e357), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e361 = i;
        if (_e361 < 4i) {
            let _e363 = (*eye);
            let _e364 = (*ray);
            let _e365 = enter;
            let _e366 = i;
            let _e369 = strideT;
            pos = (_e363 + (_e364 * (_e365 + ((f32(_e366) + 0.5f) * _e369))));
            let _e375 = hi_1[2u];
            let _e377 = pos[2u];
            height = max((_e375 - _e377), 0f);
            let _e380 = pos;
            fold = sin(dot(_e380, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e383 = fold;
            let _e384 = pos;
            let _e386 = fold;
            strata = (_e383 * sin((dot(_e384, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e386)));
            let _e390 = height;
            let _e391 = strata;
            layer = max(0f, (_e390 * (1f + (0.32f * _e391))));
            let _e396 = edge;
            let _e397 = layer;
            let _e399 = height;
            let _e405 = strata;
            density = ((smoothstep(0f, _e396, _e397) * (0.78f + (0.42f * min((_e399 / 64f), 1f)))) * (1f + (0.22f * _e405)));
            let _e409 = transmission;
            let _e410 = stepStops;
            let _e412 = density;
            nextT = (_e409 * exp2((-(_e410) * _e412)));
            let _e416 = lightA;
            let _e417 = pos;
            da = (_e416 - _e417);
            let _e419 = lightB;
            let _e420 = pos;
            db = (_e419 - _e420);
            let _e422 = da;
            let _e423 = da;
            fallA = (16384f / (16384f + dot(_e422, _e423)));
            let _e427 = db;
            let _e428 = db;
            fallB = (16384f / (16384f + dot(_e427, _e428)));
            let _e433 = p[3u];
            let _e434 = fallA;
            let _e436 = direction;
            let _e437 = da;
            let _e440 = fallA;
            let _e447 = q[3u];
            let _e448 = fallB;
            let _e450 = direction;
            let _e451 = db;
            let _e454 = fallB;
            direct = (((_e433 * _e434) * (1f + (((0.65f * dot(_e436, _e437)) * sqrt(_e440)) / 128f))) + ((_e447 * _e448) * (1f + (((0.65f * dot(_e450, _e451)) * sqrt(_e454)) / 128f))));
            let _e462 = p[3u];
            let _e464 = q[3u];
            let _e468 = direct;
            source = ((1f - (0.12f * max(_e462, _e464))) + (1.1f * _e468));
            let _e471 = transmission;
            let _e472 = nextT;
            let _e474 = source;
            let _e476 = scatter;
            scatter = (_e476 + ((_e471 - _e472) * _e474));
            let _e478 = (*lamp);
            let _e480 = pos;
            toLamp = (_e478.xyz - _e480);
            let _e482 = toLamp;
            let _e483 = toLamp;
            d2_ = dot(_e482, _e483);
            let _e486 = (*lamp)[3u];
            let _e487 = (_e486 > 0f);
            phi_797_ = _e487;
            if _e487 {
                let _e488 = d2_;
                let _e490 = (*lamp)[3u];
                let _e492 = (*lamp)[3u];
                phi_797_ = (_e488 < (_e490 * _e492));
            }
            let _e496 = phi_797_;
            if _e496 {
                let _e497 = pos;
                let _e498 = gridLo;
                let _e500 = gridScale;
                uv_1 = clamp((((_e497 - _e498) * _e500) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e504 = uv_1;
                cell = min(floor(_e504), vec3<f32>(6f, 6f, 1f));
                let _e507 = uv_1;
                let _e508 = cell;
                w = (_e507 - _e508);
                let _e511 = cell[0u];
                x = i32(_e511);
                let _e513 = x;
                if (_e513 < 4i) {
                    let _e515 = x;
                    let _e518 = (*maskA)[(_e515 & 3i)];
                    local = _e518;
                } else {
                    let _e519 = x;
                    let _e522 = (*maskB)[(_e519 & 3i)];
                    local = _e522;
                }
                let _e523 = local;
                a0_ = _e523;
                let _e524 = x;
                if (_e524 < 3i) {
                    let _e526 = x;
                    let _e530 = (*maskA)[((_e526 + 1i) & 3i)];
                    local_1 = _e530;
                } else {
                    let _e531 = x;
                    let _e535 = (*maskB)[((_e531 + 1i) & 3i)];
                    local_1 = _e535;
                }
                let _e536 = local_1;
                a1_ = _e536;
                let _e537 = a0_;
                let _e538 = a1_;
                let _e539 = a0_;
                let _e540 = a1_;
                let _e543 = cell[1u];
                let _e546 = cell[2u];
                packedBits = ((vec4<f32>(_e537, _e538, _e539, _e540) * exp2((-(_e543) - (8f * _e546)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e552 = packedBits;
                bits = floor(_e552);
                let _e554 = bits;
                shifted = floor((_e554 * 0.5f));
                let _e557 = bits;
                let _e558 = shifted;
                let _e561 = shifted;
                let _e562 = shifted;
                let _e568 = w[1u];
                vis = mix((_e557 - (_e558 * 2f)), (_e561 - (floor((_e562 * 0.5f)) * 2f)), vec4(_e568));
                let _e571 = vis;
                let _e573 = vis;
                let _e576 = w[0u];
                slices = mix(_e571.xz, _e573.yw, vec2(_e576));
                let _e580 = slices[0u];
                let _e582 = slices[1u];
                let _e584 = w[2u];
                visibility = mix(_e580, _e582, _e584);
                let _e586 = d2_;
                let _e588 = (*lamp)[3u];
                let _e590 = (*lamp)[3u];
                radial = (1f - (_e586 / (_e588 * _e590)));
                let _e594 = direction;
                let _e595 = toLamp;
                let _e597 = d2_;
                mu = (dot(_e594, _e595) / sqrt((_e597 + 64f)));
                let _e601 = mu;
                denom = (1.2025f - (0.9f * _e601));
                let _e604 = denom;
                let _e605 = denom;
                phase = (0.7975f / (_e604 * sqrt(_e605)));
                let _e609 = transmission;
                let _e610 = nextT;
                let _e612 = visibility;
                let _e614 = radial;
                let _e616 = radial;
                let _e618 = phase;
                let _e620 = shaft;
                shaft = (_e620 + (((((_e609 - _e610) * _e612) * _e614) * _e616) * _e618));
            }
            let _e622 = nextT;
            transmission = _e622;
            continue;
        } else {
            break;
        }
        continuing {
            let _e623 = i;
            i = (_e623 + 1i);
        }
    }
    let _e625 = transmission;
    let _e626 = scatter;
    let _e627 = shaft;
    return vec3<f32>(_e625, _e626, _e627);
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
    var frag_color: vec4<f32>;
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
    var param_21: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: vec2<f32>;
    var param_24: f32;
    var fogAmount: f32;
    var param_25: f32;
    var param_26: vec4<f32>;
    var phi_1250_: bool;
    var phi_1325_: bool;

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
    param_15 = 0u;
    let _e266 = frag_tex_coord0_1;
    param_16 = _e266;
    param_17 = 0i;
    let _e267 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e267;
    param_18 = 1u;
    let _e268 = frag_tex_coord1_1;
    param_19 = _e268;
    param_20 = 1i;
    let _e269 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor1_ = _e269;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e274 = sampledColor0_;
    let _e275 = frag_color;
    color0_ = (_e274 * _e275);
    if override_type_3_ {
        let _e277 = sampledColor1_;
        color1_ = _e277;
        let _e278 = color0_;
        let _e280 = color1_;
        let _e282 = (_e278.xyz + _e280.xyz);
        let _e284 = color0_[3u];
        let _e286 = color1_[3u];
        base = vec4<f32>(_e282.x, _e282.y, _e282.z, (_e284 * _e286));
    } else {
        if override_type_3_1 {
            let _e292 = sampledColor1_;
            let _e293 = frag_color;
            color1_1 = (_e292 * _e293);
            let _e295 = color0_;
            let _e297 = color1_1;
            let _e299 = (_e295.xyz + _e297.xyz);
            let _e301 = color0_[3u];
            let _e303 = color1_1[3u];
            base = vec4<f32>(_e299.x, _e299.y, _e299.z, (_e301 * _e303));
        } else {
            let _e309 = sampledColor1_;
            let _e310 = frag_color;
            color1_2 = (_e309 * _e310);
            let _e312 = color0_;
            let _e314 = color1_2;
            let _e316 = (_e312.xyz * _e314.xyz);
            base[0u] = _e316.x;
            base[1u] = _e316.y;
            base[2u] = _e316.z;
            let _e324 = color0_[3u];
            let _e326 = color1_2[3u];
            base[3u] = (_e324 * _e326);
        }
    }
    phi_1250_ = override_type_3_2;
    if override_type_3_2 {
        let _e330 = unnamed.worldLightParams;
        phi_1250_ = any((_e330.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e335 = phi_1250_;
    if _e335 {
        let _e338 = unnamed.worldLightParams[1u];
        wetness = clamp(_e338, 0f, 1f);
        let _e342 = unnamed.worldLightParams[2u];
        frost = clamp(_e342, 0f, 1f);
        let _e344 = base;
        luminance = dot(_e344.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e347 = wetness;
        let _e349 = base;
        let _e351 = (_e349.xyz * mix(1f, 0.82f, _e347));
        base[0u] = _e351.x;
        base[1u] = _e351.y;
        base[2u] = _e351.z;
        let _e358 = base;
        let _e360 = luminance;
        let _e362 = luminance;
        let _e364 = luminance;
        let _e366 = frost;
        let _e369 = mix(_e358.xyz, vec3<f32>((_e360 * 0.88f), (_e362 * 0.94f), _e364), vec3((_e366 * 0.55f)));
        base[0u] = _e369.x;
        base[1u] = _e369.y;
        base[2u] = _e369.z;
    }
    let _e378 = unnamed.materialFactors[0u];
    if (_e378 >= 0f) {
        let _e381 = unnamed.materialBaseColor;
        let _e382 = base;
        base = (_e382 * _e381);
    }
    let _e387 = unnamed.packed_indices[2i][3u];
    let _e389 = ((_e387 != 0u) && override_type_3_3);
    phi_1325_ = _e389;
    if _e389 {
        let _e390 = textureDimensions(gtaoMap, 0i);
        phi_1325_ = (vec2<i32>(_e390).x > 8i);
    }
    let _e395 = phi_1325_;
    if _e395 {
        let _e396 = sampledColor0_;
        tint_1 = _e396.xyz;
        if override_type_3_4 {
            let _e398 = sampledColor1_;
            tint_1 = _e398.xyz;
        }
        let _e400 = sampledColor0_;
        baked_1 = _e400.xyz;
        if override_type_3_5 {
            let _e402 = sampledColor1_;
            baked_1 = _e402.xyz;
        }
        let _e404 = gl_FragCoord_1;
        let _e407 = textureLoad(gtaoMap, vec2<i32>(_e404.xy), 0i);
        let _e408 = tint_1;
        param_21 = _e408;
        let _e409 = baked_1;
        param_22 = _e409;
        param_23 = _e407.xy;
        let _e412 = gl_FragCoord_1[3u];
        param_24 = _e412;
        let _e413 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24));
        let _e414 = base;
        let _e416 = (_e414.xyz * _e413);
        base[0u] = _e416.x;
        base[1u] = _e416.y;
        base[2u] = _e416.z;
    }
    let _e423 = color0_;
    let _e426 = unnamed.emissionRadiance;
    let _e429 = base;
    let _e431 = (_e429.xyz + (_e423.xyz * _e426.xyz));
    base[0u] = _e431.x;
    base[1u] = _e431.y;
    base[2u] = _e431.z;
    let _e438 = wired_advanced_fog_enabled_u0028_();
    if _e438 {
        let _e439 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e439;
        if override_type_3_6 {
            let _e440 = fogAmount;
            let _e442 = base;
            let _e444 = (_e442.xyz * (1f - _e440));
            base[0u] = _e444.x;
            base[1u] = _e444.y;
            base[2u] = _e444.z;
        } else {
            if override_type_3_7 {
                let _e451 = fogAmount;
                let _e453 = base;
                base = (_e453 * (1f - _e451));
            } else {
                if override_type_3_8 {
                    let _e455 = fogAmount;
                    let _e458 = base[3u];
                    base[3u] = (_e458 * (1f - _e455));
                } else {
                    let _e461 = base;
                    let _e464 = unnamed.advancedFogColorDensity;
                    let _e466 = fogAmount;
                    let _e468 = mix(_e461.xyz, _e464.xyz, vec3(_e466));
                    base[0u] = _e468.x;
                    base[1u] = _e468.y;
                    base[2u] = _e468.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e475 = base;
            let _e478 = fog[3u];
            let _e480 = (_e475.xyz * (1f - _e478));
            base[0u] = _e480.x;
            base[1u] = _e480.y;
            base[2u] = _e480.z;
        } else {
            if override_type_3_10 {
                let _e487 = base;
                let _e489 = fog[3u];
                base = (_e487 * (1f - _e489));
            } else {
                if override_type_3_11 {
                    let _e493 = base[3u];
                    let _e495 = fog[3u];
                    base[3u] = (_e493 * (1f - _e495));
                } else {
                    let _e499 = base;
                    let _e500 = fog;
                    let _e502 = fog[3u];
                    base = mix(_e499, _e500, vec4(_e502));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e506 = base[3u];
        if (_e506 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e508 = base;
            let _e510 = base;
            if (dot(_e508.xyz, _e510.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e514 = base;
    out_color = _e514;
    param_25 = 1f;
    let _e515 = base;
    param_26 = _e515;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_25), (&param_26));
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
