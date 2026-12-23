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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_94_: bool;

    let _e140 = (*value);
    let _e141 = (*value);
    let _e143 = all((_e140 == _e141));
    phi_94_ = _e143;
    if _e143 {
        let _e144 = (*value);
        phi_94_ = all((abs(_e144) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e149 = phi_94_;
    return _e149;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_79_: bool;

    let _e140 = (*value_1);
    let _e141 = (*value_1);
    let _e143 = all((_e140 == _e141));
    phi_79_ = _e143;
    if _e143 {
        let _e144 = (*value_1);
        phi_79_ = all((abs(_e144) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e149 = phi_79_;
    return _e149;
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
    var phi_118_: bool;
    var phi_127_: bool;
    var phi_137_: bool;
    var phi_144_: bool;
    var phi_173_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e151 = temporalOutcome_1;
    let _e152 = (_e151 != 1u);
    phi_118_ = _e152;
    if !(_e152) {
        let _e154 = temporalCurrentClip_1;
        param = _e154;
        let _e155 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_118_ = !(_e155);
    }
    let _e158 = phi_118_;
    phi_127_ = _e158;
    if !(_e158) {
        let _e160 = temporalPreviousClip_1;
        param_1 = _e160;
        let _e161 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_127_ = !(_e161);
    }
    let _e164 = phi_127_;
    phi_137_ = _e164;
    if !(_e164) {
        let _e167 = temporalCurrentClip_1[3u];
        phi_137_ = (_e167 <= 0.000001f);
    }
    let _e170 = phi_137_;
    phi_144_ = _e170;
    if !(_e170) {
        let _e173 = temporalPreviousClip_1[3u];
        phi_144_ = (_e173 <= 0.000001f);
    }
    let _e176 = phi_144_;
    if _e176 {
        return;
    }
    let _e177 = temporalCurrentClip_1;
    let _e180 = temporalCurrentClip_1[3u];
    currentNdc = (_e177.xy / vec2(_e180));
    let _e183 = temporalPreviousClip_1;
    let _e186 = temporalPreviousClip_1[3u];
    previousNdc = (_e183.xy / vec2(_e186));
    let _e189 = currentNdc;
    param_2 = _e189;
    let _e190 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e191 = !(_e190);
    phi_173_ = _e191;
    if !(_e191) {
        let _e193 = previousNdc;
        param_3 = _e193;
        let _e194 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_173_ = !(_e194);
    }
    let _e197 = phi_173_;
    if _e197 {
        return;
    }
    let _e198 = currentNdc;
    currentUv = ((_e198 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e201 = previousNdc;
    previousUv = ((_e201 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e204 = currentUv;
    let _e205 = previousUv;
    velocity = (_e204 - _e205);
    let _e207 = velocity;
    param_4 = _e207;
    let _e208 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e208) {
        return;
    }
    let _e210 = velocity;
    out_temporal_velocity = _e210;
    let _e211 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e211, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_3_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e144 = (*alpha);
        let _e147 = span;
        return clamp((abs((_e144 - alpha_test_value)) / _e147), 0f, 1f);
    } else {
        if override_type_3_1 {
            let _e150 = (*alpha);
            return clamp(((alpha_test_value - _e150) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_3_2 {
                let _e155 = (*alpha);
                return clamp(((_e155 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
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
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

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
        param_5 = _e174.xyz;
        let _e176 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e176.x;
        c_1[1u] = _e176.y;
        c_1[2u] = _e176.z;
    }
    let _e183 = (*slot);
    if (lightmap_slot == (_e183 + 1i)) {
        let _e186 = c_1;
        param_6 = _e186.xyz;
        let _e188 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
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
    var phi_833_: bool;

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
            phi_833_ = _e472;
            if _e472 {
                let _e473 = d2_;
                let _e475 = (*lamp)[3u];
                let _e477 = (*lamp)[3u];
                phi_833_ = (_e473 < (_e475 * _e477));
            }
            let _e481 = phi_833_;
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
    var fogAmount: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: vec4<f32>;
    var phi_1159_: bool;

    let _e166 = unnamed.fogEyeT[3u];
    if (_e166 > 0f) {
        let _e168 = fog_tex_coord_1;
        let _e170 = unnamed.fogEyeT;
        let _e174 = unnamed.fogEyeT;
        param_7 = _e174.xyz;
        param_8 = (_e168 - _e170.xyz);
        let _e177 = unnamed.fogDistanceVector;
        param_9 = _e177;
        let _e179 = unnamed.fogDepthVector;
        param_10 = _e179;
        let _e182 = unnamed.fogEyeT[3u];
        param_11 = _e182;
        let _e184 = unnamed.fogLamp;
        param_12 = _e184;
        let _e186 = unnamed.fogMaskA;
        param_13 = _e186;
        let _e188 = unnamed.fogMaskB;
        param_14 = _e188;
        let _e189 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e189;
        let _e191 = transfer[0u];
        opacity = (1f - _e191);
        let _e194 = unnamed.fogColor;
        let _e197 = transfer[1u];
        let _e200 = unnamed.fogRgb;
        let _e203 = transfer[2u];
        let _e206 = opacity;
        let _e209 = (((_e194.xyz * _e197) + (_e200.xyz * _e203)) / vec3(max(_e206, 0.000001f)));
        let _e210 = opacity;
        let _e213 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e209.x, _e209.y, _e209.z, (_e210 * _e213));
    } else {
        let _e222 = unnamed.packed_indices[0i][3u];
        let _e228 = unnamed.packed_indices[0i][3u];
        let _e233 = fog_tex_coord_1;
        let _e235 = textureSample(wired_bindless_images[(_e222 & 4095u)], wired_bindless_samplers[((_e228 >> bitcast<u32>(12i)) & 255u)], _e233.xy);
        let _e237 = unnamed.fogColor;
        fog = (_e235 * _e237);
    }
    param_15 = 0u;
    let _e239 = frag_tex_coord0_1;
    param_16 = _e239;
    param_17 = 0i;
    let _e240 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e240;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e245 = sampledColor0_;
    let _e246 = frag_color;
    color0_ = (_e245 * _e246);
    let _e248 = color0_;
    base = _e248;
    if override_type_3_3 {
        let _e250 = color0_[3u];
        if (_e250 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e253 = color0_[3u];
            if (_e253 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_5 {
                let _e256 = color0_[3u];
                if (_e256 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e258 = color0_;
    base = _e258;
    phi_1159_ = override_type_3_6;
    if override_type_3_6 {
        let _e260 = unnamed.worldLightParams;
        phi_1159_ = any((_e260.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e265 = phi_1159_;
    if _e265 {
        let _e268 = unnamed.worldLightParams[1u];
        wetness = clamp(_e268, 0f, 1f);
        let _e272 = unnamed.worldLightParams[2u];
        frost = clamp(_e272, 0f, 1f);
        let _e274 = base;
        luminance = dot(_e274.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e277 = wetness;
        let _e279 = base;
        let _e281 = (_e279.xyz * mix(1f, 0.82f, _e277));
        base[0u] = _e281.x;
        base[1u] = _e281.y;
        base[2u] = _e281.z;
        let _e288 = base;
        let _e290 = luminance;
        let _e292 = luminance;
        let _e294 = luminance;
        let _e296 = frost;
        let _e299 = mix(_e288.xyz, vec3<f32>((_e290 * 0.88f), (_e292 * 0.94f), _e294), vec3((_e296 * 0.55f)));
        base[0u] = _e299.x;
        base[1u] = _e299.y;
        base[2u] = _e299.z;
    }
    let _e308 = unnamed.materialFactors[0u];
    if (_e308 >= 0f) {
        let _e311 = unnamed.materialBaseColor;
        let _e312 = base;
        base = (_e312 * _e311);
    }
    let _e314 = color0_;
    let _e317 = unnamed.emissionRadiance;
    let _e320 = base;
    let _e322 = (_e320.xyz + (_e314.xyz * _e317.xyz));
    base[0u] = _e322.x;
    base[1u] = _e322.y;
    base[2u] = _e322.z;
    let _e329 = wired_advanced_fog_enabled_u0028_();
    if _e329 {
        let _e330 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e330;
        if override_type_3_7 {
            let _e331 = fogAmount;
            let _e333 = base;
            let _e335 = (_e333.xyz * (1f - _e331));
            base[0u] = _e335.x;
            base[1u] = _e335.y;
            base[2u] = _e335.z;
        } else {
            if override_type_3_8 {
                let _e342 = fogAmount;
                let _e344 = base;
                base = (_e344 * (1f - _e342));
            } else {
                if override_type_3_9 {
                    let _e346 = fogAmount;
                    let _e349 = base[3u];
                    base[3u] = (_e349 * (1f - _e346));
                } else {
                    let _e352 = base;
                    let _e355 = unnamed.advancedFogColorDensity;
                    let _e357 = fogAmount;
                    let _e359 = mix(_e352.xyz, _e355.xyz, vec3(_e357));
                    base[0u] = _e359.x;
                    base[1u] = _e359.y;
                    base[2u] = _e359.z;
                }
            }
        }
    } else {
        if override_type_3_10 {
            let _e366 = base;
            let _e369 = fog[3u];
            let _e371 = (_e366.xyz * (1f - _e369));
            base[0u] = _e371.x;
            base[1u] = _e371.y;
            base[2u] = _e371.z;
        } else {
            if override_type_3_11 {
                let _e378 = base;
                let _e380 = fog[3u];
                base = (_e378 * (1f - _e380));
            } else {
                if override_type_3_12 {
                    let _e384 = base[3u];
                    let _e386 = fog[3u];
                    base[3u] = (_e384 * (1f - _e386));
                } else {
                    let _e390 = base;
                    let _e391 = fog;
                    let _e393 = fog[3u];
                    base = mix(_e390, _e391, vec4(_e393));
                }
            }
        }
    }
    if override_type_3_13 {
        let _e397 = base[3u];
        if (_e397 == 0f) {
            discard;
        }
    } else {
        if override_type_3_14 {
            let _e399 = base;
            let _e401 = base;
            if (dot(_e399.xyz, _e401.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e405 = base;
    out_color = _e405;
    let _e407 = color0_[3u];
    param_18 = _e407;
    let _e408 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_18));
    param_19 = _e408;
    let _e409 = base;
    param_20 = _e409;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_19), (&param_20));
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
