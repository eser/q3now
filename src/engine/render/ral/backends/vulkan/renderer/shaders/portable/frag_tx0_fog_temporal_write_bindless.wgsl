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
override override_type_5_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_5_1: bool = (alpha_test_func == 2i);
override override_type_5_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_5_3: bool = (alpha_test_func == 1i);
override override_type_5_4: bool = (alpha_test_func == 2i);
override override_type_5_5: bool = (alpha_test_func == 3i);
override override_type_5_6: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_5_7: bool = (acff == 1i);
override override_type_5_8: bool = (acff == 2i);
override override_type_5_9: bool = (acff == 3i);
override override_type_5_10: bool = (acff == 1i);
override override_type_5_11: bool = (acff == 2i);
override override_type_5_12: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_13: bool = (discard_mode == 1i);
override override_type_5_14: bool = (discard_mode == 2i);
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
var<private> modelPosition_1: vec3<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_136_: bool;

    let _e143 = (*value);
    let _e144 = (*value);
    let _e146 = all((_e143 == _e144));
    phi_136_ = _e146;
    if _e146 {
        let _e147 = (*value);
        phi_136_ = all((abs(_e147) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e152 = phi_136_;
    return _e152;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_121_: bool;

    let _e143 = (*value_1);
    let _e144 = (*value_1);
    let _e146 = all((_e143 == _e144));
    phi_121_ = _e146;
    if _e146 {
        let _e147 = (*value_1);
        phi_121_ = all((abs(_e147) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e152 = phi_121_;
    return _e152;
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
    var phi_159_: bool;
    var phi_168_: bool;
    var phi_177_: bool;
    var phi_184_: bool;
    var phi_213_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e154 = temporalOutcome_1;
    let _e155 = (_e154 != 1u);
    phi_159_ = _e155;
    if !(_e155) {
        let _e157 = temporalCurrentClip_1;
        param = _e157;
        let _e158 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_159_ = !(_e158);
    }
    let _e161 = phi_159_;
    phi_168_ = _e161;
    if !(_e161) {
        let _e163 = temporalPreviousClip_1;
        param_1 = _e163;
        let _e164 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_168_ = !(_e164);
    }
    let _e167 = phi_168_;
    phi_177_ = _e167;
    if !(_e167) {
        let _e170 = temporalCurrentClip_1[3u];
        phi_177_ = (_e170 <= 0.000001f);
    }
    let _e173 = phi_177_;
    phi_184_ = _e173;
    if !(_e173) {
        let _e176 = temporalPreviousClip_1[3u];
        phi_184_ = (_e176 <= 0.000001f);
    }
    let _e179 = phi_184_;
    if _e179 {
        return;
    }
    let _e180 = temporalCurrentClip_1;
    let _e183 = temporalCurrentClip_1[3u];
    currentNdc = (_e180.xy / vec2(_e183));
    let _e186 = temporalPreviousClip_1;
    let _e189 = temporalPreviousClip_1[3u];
    previousNdc = (_e186.xy / vec2(_e189));
    let _e192 = currentNdc;
    param_2 = _e192;
    let _e193 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e194 = !(_e193);
    phi_213_ = _e194;
    if !(_e194) {
        let _e196 = previousNdc;
        param_3 = _e196;
        let _e197 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_213_ = !(_e197);
    }
    let _e200 = phi_213_;
    if _e200 {
        return;
    }
    let _e201 = currentNdc;
    currentUv = ((_e201 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e204 = previousNdc;
    previousUv = ((_e204 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e207 = currentUv;
    let _e208 = previousUv;
    velocity = (_e207 - _e208);
    let _e210 = velocity;
    param_4 = _e210;
    let _e211 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e211) {
        return;
    }
    let _e213 = velocity;
    out_temporal_velocity = _e213;
    let _e214 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e214, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_5_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e147 = (*alpha);
        let _e150 = span;
        return clamp((abs((_e147 - alpha_test_value)) / _e150), 0f, 1f);
    } else {
        if override_type_5_1 {
            let _e153 = (*alpha);
            return clamp(((alpha_test_value - _e153) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_5_2 {
                let _e158 = (*alpha);
                return clamp(((_e158 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e145 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e145 + 0.5f));
    let _e150 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e152 = fogType;
    let _e155 = fogType;
    return (((_e150 > 0.5f) && (_e152 >= 1i)) && (_e155 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e145 = wired_advanced_fog_enabled_u0028_();
    if !(_e145) {
        return 0f;
    }
    let _e148 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e148, 0.000001f));
    let _e153 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e153 + 0.5f));
    let _e156 = fogType_1;
    if (_e156 == 1i) {
        let _e160 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e160 <= 0f) {
            return 0f;
        }
        let _e162 = viewDepth;
        let _e165 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e162 / _e165), 0f, 1f);
    }
    let _e170 = unnamed.advancedFogColorDensity[3u];
    let _e172 = viewDepth;
    opticalDepth = (max(_e170, 0f) * _e172);
    let _e174 = fogType_1;
    if (_e174 == 2i) {
        let _e176 = opticalDepth;
        return clamp((1f - exp(-(_e176))), 0f, 1f);
    }
    let _e181 = opticalDepth;
    let _e182 = opticalDepth;
    return clamp((1f - exp(-((_e181 * _e182)))), 0f, 1f);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e150 = (*position);
    let _e151 = (*anchor);
    delta = (_e150 - _e151.xyz);
    let _e154 = (*axis);
    let _e155 = (*normal);
    facing = max(dot(_e154, _e155), 0f);
    let _e158 = facing;
    let _e159 = delta;
    let _e160 = delta;
    let _e163 = (*anchor)[3u];
    w = (_e158 / (1f + (dot(_e159, _e160) * _e163)));
    let _e167 = (*irradiance);
    let _e172 = w;
    let _e173 = w;
    return (vec4<f32>(_e167.x, _e167.y, _e167.z, 1f) * (_e172 * _e173));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e145 = (*rgb);
    let _e148 = unnamed.worldLightParams[0u];
    boosted = (_e145 * _e148);
    let _e151 = boosted[0u];
    let _e153 = boosted[1u];
    let _e155 = boosted[2u];
    peak = max(_e151, max(_e153, _e155));
    let _e158 = peak;
    if (_e158 > 1f) {
        let _e160 = peak;
        let _e161 = boosted;
        boosted = (_e161 / vec3(_e160));
    }
    let _e164 = boosted;
    return _e164;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e146 = (*c);
    (*c) = max(_e146, vec3<f32>(0f, 0f, 0f));
    let _e148 = (*c);
    cutoff = (_e148 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e150 = (*c);
    lo = (_e150 / vec3(12.92f));
    let _e153 = (*c);
    hi = pow(((_e153 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e158 = hi;
    let _e159 = lo;
    let _e160 = cutoff;
    return mix(_e158, _e159, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e160));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e148 = (*role);
    let _e150 = (*role);
    let _e155 = unnamed.packed_indices[(_e148 / 4u)][(_e150 % 4u)];
    let _e158 = (*role);
    let _e160 = (*role);
    let _e165 = unnamed.packed_indices[(_e158 / 4u)][(_e160 % 4u)];
    let _e170 = (*uv);
    let _e171 = textureSample(wired_bindless_images[(_e155 & 4095u)], wired_bindless_samplers[((_e165 >> bitcast<u32>(12i)) & 255u)], _e170);
    c_1 = _e171;
    let _e172 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e172))) == 0i) {
        let _e177 = c_1;
        param_5 = _e177.xyz;
        let _e179 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e179.x;
        c_1[1u] = _e179.y;
        c_1[2u] = _e179.z;
    }
    let _e186 = (*slot);
    if (lightmap_slot == (_e186 + 1i)) {
        let _e189 = c_1;
        param_6 = _e189.xyz;
        let _e191 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e191.x;
        c_1[1u] = _e191.y;
        c_1[2u] = _e191.z;
    }
    let _e198 = c_1;
    return _e198;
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
    var w_1: vec3<f32>;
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
    var phi_872_: bool;

    let _e210 = (*lower);
    lo_1 = _e210.xyz;
    let _e212 = (*upper);
    hi_1 = _e212.xyz;
    let _e214 = (*ray);
    let _e217 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e214)) / max(abs(_e217), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e221 = lo_1;
    let _e222 = (*eye);
    let _e224 = inv;
    a = ((_e221 - _e222) * _e224);
    let _e226 = hi_1;
    let _e227 = (*eye);
    let _e229 = inv;
    b = ((_e226 - _e227) * _e229);
    let _e231 = a;
    let _e232 = b;
    nearT = min(_e231, _e232);
    let _e234 = a;
    let _e235 = b;
    farT = max(_e234, _e235);
    let _e238 = nearT[0u];
    let _e240 = nearT[1u];
    let _e242 = nearT[2u];
    enter = max(0f, max(_e238, max(_e240, _e242)));
    let _e247 = farT[0u];
    let _e249 = farT[1u];
    let _e251 = farT[2u];
    leave = min(1f, min(_e247, min(_e249, _e251)));
    let _e255 = leave;
    let _e256 = enter;
    if (_e255 <= _e256) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e259 = (*lower)[3u];
    let _e261 = scale;
    p = floor((vec4(_e259) / _e261));
    let _e265 = (*upper)[3u];
    let _e267 = scale;
    q = floor((vec4(_e265) / _e267));
    let _e270 = p;
    let _e271 = p;
    p = ((_e270 - (floor((_e271 / vec4(64f))) * 64f)) / vec4(63f));
    let _e279 = q;
    let _e280 = q;
    q = ((_e279 - (floor((_e280 / vec4(64f))) * 64f)) / vec4(63f));
    let _e288 = hi_1;
    let _e289 = lo_1;
    extent = ((_e288 - _e289) + vec3<f32>(0f, 0f, 128f));
    let _e292 = lo_1;
    let _e293 = p;
    let _e295 = extent;
    lightA = (_e292 + (_e293.xyz * _e295));
    let _e298 = lo_1;
    let _e299 = q;
    let _e301 = extent;
    lightB = (_e298 + (_e299.xyz * _e301));
    let _e305 = hi_1[2u];
    let _e307 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e305 - _e307) * 0.4f)));
    let _e312 = (*ray);
    distanceToSurface = max(length(_e312), 0.0001f);
    let _e315 = (*ray);
    let _e316 = distanceToSurface;
    direction = (_e315 / vec3(_e316));
    let _e319 = leave;
    let _e320 = enter;
    strideT = ((_e319 - _e320) * 0.25f);
    let _e323 = distanceToSurface;
    let _e324 = strideT;
    let _e326 = (*extinction);
    stepStops = ((_e323 * _e324) * _e326);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e328 = lo_1;
    let _e329 = (*lamp);
    let _e332 = (*lamp)[3u];
    gridLo = max(_e328, (_e329.xyz - vec3(_e332)));
    let _e336 = hi_1;
    let _e337 = (*lamp);
    let _e340 = (*lamp)[3u];
    gridHi = min(_e336, (_e337.xyz + vec3(_e340)));
    let _e344 = gridHi;
    let _e345 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e344 - _e345), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e349 = i;
        if (_e349 < 4i) {
            let _e351 = (*eye);
            let _e352 = (*ray);
            let _e353 = enter;
            let _e354 = i;
            let _e357 = strideT;
            pos = (_e351 + (_e352 * (_e353 + ((f32(_e354) + 0.5f) * _e357))));
            let _e363 = hi_1[2u];
            let _e365 = pos[2u];
            height = max((_e363 - _e365), 0f);
            let _e368 = pos;
            fold = sin(dot(_e368, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e371 = fold;
            let _e372 = pos;
            let _e374 = fold;
            strata = (_e371 * sin((dot(_e372, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e374)));
            let _e378 = height;
            let _e379 = strata;
            layer = max(0f, (_e378 * (1f + (0.32f * _e379))));
            let _e384 = edge;
            let _e385 = layer;
            let _e387 = height;
            let _e393 = strata;
            density = ((smoothstep(0f, _e384, _e385) * (0.78f + (0.42f * min((_e387 / 64f), 1f)))) * (1f + (0.22f * _e393)));
            let _e397 = transmission;
            let _e398 = stepStops;
            let _e400 = density;
            nextT = (_e397 * exp2((-(_e398) * _e400)));
            let _e404 = lightA;
            let _e405 = pos;
            da = (_e404 - _e405);
            let _e407 = lightB;
            let _e408 = pos;
            db = (_e407 - _e408);
            let _e410 = da;
            let _e411 = da;
            fallA = (16384f / (16384f + dot(_e410, _e411)));
            let _e415 = db;
            let _e416 = db;
            fallB = (16384f / (16384f + dot(_e415, _e416)));
            let _e421 = p[3u];
            let _e422 = fallA;
            let _e424 = direction;
            let _e425 = da;
            let _e428 = fallA;
            let _e435 = q[3u];
            let _e436 = fallB;
            let _e438 = direction;
            let _e439 = db;
            let _e442 = fallB;
            direct = (((_e421 * _e422) * (1f + (((0.65f * dot(_e424, _e425)) * sqrt(_e428)) / 128f))) + ((_e435 * _e436) * (1f + (((0.65f * dot(_e438, _e439)) * sqrt(_e442)) / 128f))));
            let _e450 = p[3u];
            let _e452 = q[3u];
            let _e456 = direct;
            source = ((1f - (0.12f * max(_e450, _e452))) + (1.1f * _e456));
            let _e459 = transmission;
            let _e460 = nextT;
            let _e462 = source;
            let _e464 = scatter;
            scatter = (_e464 + ((_e459 - _e460) * _e462));
            let _e466 = (*lamp);
            let _e468 = pos;
            toLamp = (_e466.xyz - _e468);
            let _e470 = toLamp;
            let _e471 = toLamp;
            d2_ = dot(_e470, _e471);
            let _e474 = (*lamp)[3u];
            let _e475 = (_e474 > 0f);
            phi_872_ = _e475;
            if _e475 {
                let _e476 = d2_;
                let _e478 = (*lamp)[3u];
                let _e480 = (*lamp)[3u];
                phi_872_ = (_e476 < (_e478 * _e480));
            }
            let _e484 = phi_872_;
            if _e484 {
                let _e485 = pos;
                let _e486 = gridLo;
                let _e488 = gridScale;
                uv_1 = clamp((((_e485 - _e486) * _e488) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e492 = uv_1;
                cell = min(floor(_e492), vec3<f32>(6f, 6f, 1f));
                let _e495 = uv_1;
                let _e496 = cell;
                w_1 = (_e495 - _e496);
                let _e499 = cell[0u];
                x = i32(_e499);
                let _e501 = x;
                if (_e501 < 4i) {
                    let _e503 = x;
                    let _e506 = (*maskA)[(_e503 & 3i)];
                    local = _e506;
                } else {
                    let _e507 = x;
                    let _e510 = (*maskB)[(_e507 & 3i)];
                    local = _e510;
                }
                let _e511 = local;
                a0_ = _e511;
                let _e512 = x;
                if (_e512 < 3i) {
                    let _e514 = x;
                    let _e518 = (*maskA)[((_e514 + 1i) & 3i)];
                    local_1 = _e518;
                } else {
                    let _e519 = x;
                    let _e523 = (*maskB)[((_e519 + 1i) & 3i)];
                    local_1 = _e523;
                }
                let _e524 = local_1;
                a1_ = _e524;
                let _e525 = a0_;
                let _e526 = a1_;
                let _e527 = a0_;
                let _e528 = a1_;
                let _e531 = cell[1u];
                let _e534 = cell[2u];
                packedBits = ((vec4<f32>(_e525, _e526, _e527, _e528) * exp2((-(_e531) - (8f * _e534)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e540 = packedBits;
                bits = floor(_e540);
                let _e542 = bits;
                shifted = floor((_e542 * 0.5f));
                let _e545 = bits;
                let _e546 = shifted;
                let _e549 = shifted;
                let _e550 = shifted;
                let _e556 = w_1[1u];
                vis = mix((_e545 - (_e546 * 2f)), (_e549 - (floor((_e550 * 0.5f)) * 2f)), vec4(_e556));
                let _e559 = vis;
                let _e561 = vis;
                let _e564 = w_1[0u];
                slices = mix(_e559.xz, _e561.yw, vec2(_e564));
                let _e568 = slices[0u];
                let _e570 = slices[1u];
                let _e572 = w_1[2u];
                visibility = mix(_e568, _e570, _e572);
                let _e574 = d2_;
                let _e576 = (*lamp)[3u];
                let _e578 = (*lamp)[3u];
                radial = (1f - (_e574 / (_e576 * _e578)));
                let _e582 = direction;
                let _e583 = toLamp;
                let _e585 = d2_;
                mu = (dot(_e582, _e583) / sqrt((_e585 + 64f)));
                let _e589 = mu;
                denom = (1.2025f - (0.9f * _e589));
                let _e592 = denom;
                let _e593 = denom;
                phase = (0.7975f / (_e592 * sqrt(_e593)));
                let _e597 = transmission;
                let _e598 = nextT;
                let _e600 = visibility;
                let _e602 = radial;
                let _e604 = radial;
                let _e606 = phase;
                let _e608 = shaft;
                shaft = (_e608 + (((((_e597 - _e598) * _e600) * _e602) * _e604) * _e606));
            }
            let _e610 = nextT;
            transmission = _e610;
            continue;
        } else {
            break;
        }
        continuing {
            let _e611 = i;
            i = (_e611 + 1i);
        }
    }
    let _e613 = transmission;
    let _e614 = scatter;
    let _e615 = shaft;
    return vec3<f32>(_e613, _e614, _e615);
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
    var color0_: vec4<f32>;
    var basis: mat3x3<f32>;
    var position_1: vec3<f32>;
    var n: vec3<f32>;
    var gi: vec4<f32>;
    var i_1: i32;
    var param_19: vec4<f32>;
    var param_20: vec3<f32>;
    var param_21: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: vec3<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_24: f32;
    var param_25: f32;
    var param_26: vec4<f32>;
    var phi_1327_: bool;

    let _e180 = unnamed.fogEyeT[3u];
    if (_e180 > 0f) {
        let _e182 = fog_tex_coord_1;
        let _e184 = unnamed.fogEyeT;
        let _e188 = unnamed.fogEyeT;
        param_7 = _e188.xyz;
        param_8 = (_e182 - _e184.xyz);
        let _e191 = unnamed.fogDistanceVector;
        param_9 = _e191;
        let _e193 = unnamed.fogDepthVector;
        param_10 = _e193;
        let _e196 = unnamed.fogEyeT[3u];
        param_11 = _e196;
        let _e198 = unnamed.fogLamp;
        param_12 = _e198;
        let _e200 = unnamed.fogMaskA;
        param_13 = _e200;
        let _e202 = unnamed.fogMaskB;
        param_14 = _e202;
        let _e203 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e203;
        let _e205 = transfer[0u];
        opacity = (1f - _e205);
        let _e208 = unnamed.fogColor;
        let _e211 = transfer[1u];
        let _e214 = unnamed.fogRgb;
        let _e217 = transfer[2u];
        let _e220 = opacity;
        let _e223 = (((_e208.xyz * _e211) + (_e214.xyz * _e217)) / vec3(max(_e220, 0.000001f)));
        let _e224 = opacity;
        let _e227 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e223.x, _e223.y, _e223.z, (_e224 * _e227));
    } else {
        let _e236 = unnamed.packed_indices[0i][3u];
        let _e242 = unnamed.packed_indices[0i][3u];
        let _e247 = fog_tex_coord_1;
        let _e249 = textureSample(wired_bindless_images[(_e236 & 4095u)], wired_bindless_samplers[((_e242 >> bitcast<u32>(12i)) & 255u)], _e247.xy);
        let _e251 = unnamed.fogColor;
        fog = (_e249 * _e251);
    }
    let _e253 = frag_color0In_1;
    param_15 = _e253.xyz;
    let _e255 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e257 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e255.x, _e255.y, _e255.z, _e257);
    param_16 = 0u;
    let _e262 = frag_tex_coord0_1;
    param_17 = _e262;
    param_18 = 0i;
    let _e263 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e263;
    let _e264 = sampledColor0_;
    let _e265 = frag_color0_;
    color0_ = (_e264 * _e265);
    let _e269 = unnamed.emissionRadiance[3u];
    if (_e269 == 1f) {
        let _e273 = unnamed._pad_to_fog_light[13i];
        let _e274 = _e273.xyz;
        let _e277 = unnamed._pad_to_fog_light[14i];
        let _e278 = _e277.xyz;
        let _e281 = unnamed._pad_to_fog_light[15i];
        let _e282 = _e281.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e274.x, _e274.y, _e274.z), vec3<f32>(_e278.x, _e278.y, _e278.z), vec3<f32>(_e282.x, _e282.y, _e282.z));
        let _e296 = basis;
        let _e297 = modelPosition_1;
        position_1 = (_e296 * _e297);
        let _e299 = position_1;
        let _e300 = dpdx(_e299);
        let _e301 = position_1;
        let _e302 = dpdy(_e301);
        n = cross(_e300, _e302);
        let _e304 = n;
        let _e305 = n;
        let _e309 = n;
        n = (_e309 * inverseSqrt(max(dot(_e304, _e305), 0.00000000000000000001f)));
        let _e311 = n;
        let _e314 = unnamed._pad_to_fog_light[16i];
        let _e316 = position_1;
        if (dot(_e311, (_e314.xyz - _e316)) < 0f) {
            let _e320 = n;
            n = -(_e320);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i_1 = 1i;
        loop {
            let _e322 = i_1;
            if (_e322 < 13i) {
                let _e324 = i_1;
                let _e328 = unnamed._pad_to_fog_light[_e324][3u];
                if (_e328 <= 0f) {
                    break;
                }
                let _e330 = i_1;
                let _e331 = i_1;
                let _e333 = i_1;
                let _e337 = unnamed._pad_to_fog_light[_e330];
                param_19 = _e337;
                let _e340 = unnamed._pad_to_fog_light[(_e331 + 1i)];
                param_20 = _e340.xyz;
                let _e344 = unnamed._pad_to_fog_light[(_e333 + 2i)];
                param_21 = _e344.xyz;
                let _e346 = position_1;
                param_22 = _e346;
                let _e347 = n;
                param_23 = _e347;
                let _e348 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_19), (&param_20), (&param_21), (&param_22), (&param_23));
                let _e349 = gi;
                gi = (_e349 + _e348);
                continue;
            } else {
                break;
            }
            continuing {
                let _e351 = i_1;
                i_1 = (_e351 + 3i);
            }
        }
        let _e353 = sampledColor0_;
        let _e355 = gi;
        let _e359 = gi[3u];
        let _e363 = color0_;
        let _e365 = (_e363.xyz + ((_e353.xyz * _e355.xyz) / vec3(max(1f, _e359))));
        color0_[0u] = _e365.x;
        color0_[1u] = _e365.y;
        color0_[2u] = _e365.z;
    }
    let _e372 = color0_;
    base = _e372;
    if override_type_5_3 {
        let _e374 = color0_[3u];
        if (_e374 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_4 {
            let _e377 = color0_[3u];
            if (_e377 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_5 {
                let _e380 = color0_[3u];
                if (_e380 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e382 = color0_;
    base = _e382;
    phi_1327_ = override_type_5_6;
    if override_type_5_6 {
        let _e384 = unnamed.worldLightParams;
        phi_1327_ = any((_e384.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e389 = phi_1327_;
    if _e389 {
        let _e392 = unnamed.worldLightParams[1u];
        wetness = clamp(_e392, 0f, 1f);
        let _e396 = unnamed.worldLightParams[2u];
        frost = clamp(_e396, 0f, 1f);
        let _e398 = base;
        luminance = dot(_e398.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e401 = wetness;
        let _e403 = base;
        let _e405 = (_e403.xyz * mix(1f, 0.82f, _e401));
        base[0u] = _e405.x;
        base[1u] = _e405.y;
        base[2u] = _e405.z;
        let _e412 = base;
        let _e414 = luminance;
        let _e416 = luminance;
        let _e418 = luminance;
        let _e420 = frost;
        let _e423 = mix(_e412.xyz, vec3<f32>((_e414 * 0.88f), (_e416 * 0.94f), _e418), vec3((_e420 * 0.55f)));
        base[0u] = _e423.x;
        base[1u] = _e423.y;
        base[2u] = _e423.z;
    }
    let _e432 = unnamed.materialFactors[0u];
    if (_e432 >= 0f) {
        let _e435 = unnamed.materialBaseColor;
        let _e436 = base;
        base = (_e436 * _e435);
    }
    let _e438 = color0_;
    let _e441 = unnamed.emissionRadiance;
    let _e444 = base;
    let _e446 = (_e444.xyz + (_e438.xyz * _e441.xyz));
    base[0u] = _e446.x;
    base[1u] = _e446.y;
    base[2u] = _e446.z;
    let _e453 = wired_advanced_fog_enabled_u0028_();
    if _e453 {
        let _e454 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e454;
        if override_type_5_7 {
            let _e455 = fogAmount;
            let _e457 = base;
            let _e459 = (_e457.xyz * (1f - _e455));
            base[0u] = _e459.x;
            base[1u] = _e459.y;
            base[2u] = _e459.z;
        } else {
            if override_type_5_8 {
                let _e466 = fogAmount;
                let _e468 = base;
                base = (_e468 * (1f - _e466));
            } else {
                if override_type_5_9 {
                    let _e470 = fogAmount;
                    let _e473 = base[3u];
                    base[3u] = (_e473 * (1f - _e470));
                } else {
                    let _e476 = base;
                    let _e479 = unnamed.advancedFogColorDensity;
                    let _e481 = fogAmount;
                    let _e483 = mix(_e476.xyz, _e479.xyz, vec3(_e481));
                    base[0u] = _e483.x;
                    base[1u] = _e483.y;
                    base[2u] = _e483.z;
                }
            }
        }
    } else {
        if override_type_5_10 {
            let _e490 = base;
            let _e493 = fog[3u];
            let _e495 = (_e490.xyz * (1f - _e493));
            base[0u] = _e495.x;
            base[1u] = _e495.y;
            base[2u] = _e495.z;
        } else {
            if override_type_5_11 {
                let _e502 = base;
                let _e504 = fog[3u];
                base = (_e502 * (1f - _e504));
            } else {
                if override_type_5_12 {
                    let _e508 = base[3u];
                    let _e510 = fog[3u];
                    base[3u] = (_e508 * (1f - _e510));
                } else {
                    let _e514 = base;
                    let _e515 = fog;
                    let _e517 = fog[3u];
                    base = mix(_e514, _e515, vec4(_e517));
                }
            }
        }
    }
    if override_type_5_13 {
        let _e521 = base[3u];
        if (_e521 == 0f) {
            discard;
        }
    } else {
        if override_type_5_14 {
            let _e523 = base;
            let _e525 = base;
            if (dot(_e523.xyz, _e525.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e529 = base;
    out_color = _e529;
    let _e531 = color0_[3u];
    param_24 = _e531;
    let _e532 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_24));
    param_25 = _e532;
    let _e533 = base;
    param_26 = _e533;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_25), (&param_26));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
