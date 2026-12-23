enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    ent_color0_: vec4<f32>,
    ent_color1_: vec4<f32>,
    ent_color2_: vec4<f32>,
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

    let _e138 = (*value);
    let _e139 = (*value);
    let _e141 = all((_e138 == _e139));
    phi_94_ = _e141;
    if _e141 {
        let _e142 = (*value);
        phi_94_ = all((abs(_e142) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e147 = phi_94_;
    return _e147;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_79_: bool;

    let _e138 = (*value_1);
    let _e139 = (*value_1);
    let _e141 = all((_e138 == _e139));
    phi_79_ = _e141;
    if _e141 {
        let _e142 = (*value_1);
        phi_79_ = all((abs(_e142) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e147 = phi_79_;
    return _e147;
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
    let _e149 = temporalOutcome_1;
    let _e150 = (_e149 != 1u);
    phi_118_ = _e150;
    if !(_e150) {
        let _e152 = temporalCurrentClip_1;
        param = _e152;
        let _e153 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_118_ = !(_e153);
    }
    let _e156 = phi_118_;
    phi_127_ = _e156;
    if !(_e156) {
        let _e158 = temporalPreviousClip_1;
        param_1 = _e158;
        let _e159 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_127_ = !(_e159);
    }
    let _e162 = phi_127_;
    phi_137_ = _e162;
    if !(_e162) {
        let _e165 = temporalCurrentClip_1[3u];
        phi_137_ = (_e165 <= 0.000001f);
    }
    let _e168 = phi_137_;
    phi_144_ = _e168;
    if !(_e168) {
        let _e171 = temporalPreviousClip_1[3u];
        phi_144_ = (_e171 <= 0.000001f);
    }
    let _e174 = phi_144_;
    if _e174 {
        return;
    }
    let _e175 = temporalCurrentClip_1;
    let _e178 = temporalCurrentClip_1[3u];
    currentNdc = (_e175.xy / vec2(_e178));
    let _e181 = temporalPreviousClip_1;
    let _e184 = temporalPreviousClip_1[3u];
    previousNdc = (_e181.xy / vec2(_e184));
    let _e187 = currentNdc;
    param_2 = _e187;
    let _e188 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e189 = !(_e188);
    phi_173_ = _e189;
    if !(_e189) {
        let _e191 = previousNdc;
        param_3 = _e191;
        let _e192 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_173_ = !(_e192);
    }
    let _e195 = phi_173_;
    if _e195 {
        return;
    }
    let _e196 = currentNdc;
    currentUv = ((_e196 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e199 = previousNdc;
    previousUv = ((_e199 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e202 = currentUv;
    let _e203 = previousUv;
    velocity = (_e202 - _e203);
    let _e205 = velocity;
    param_4 = _e205;
    let _e206 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e206) {
        return;
    }
    let _e208 = velocity;
    out_temporal_velocity = _e208;
    let _e209 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e209, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_3_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e142 = (*alpha);
        let _e145 = span;
        return clamp((abs((_e142 - alpha_test_value)) / _e145), 0f, 1f);
    } else {
        if override_type_3_1 {
            let _e148 = (*alpha);
            return clamp(((alpha_test_value - _e148) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_3_2 {
                let _e153 = (*alpha);
                return clamp(((_e153 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e140 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e140 + 0.5f));
    let _e145 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e147 = fogType;
    let _e150 = fogType;
    return (((_e145 > 0.5f) && (_e147 >= 1i)) && (_e150 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e140 = wired_advanced_fog_enabled_u0028_();
    if !(_e140) {
        return 0f;
    }
    let _e143 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e143, 0.000001f));
    let _e148 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e148 + 0.5f));
    let _e151 = fogType_1;
    if (_e151 == 1i) {
        let _e155 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e155 <= 0f) {
            return 0f;
        }
        let _e157 = viewDepth;
        let _e160 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e157 / _e160), 0f, 1f);
    }
    let _e165 = unnamed.advancedFogColorDensity[3u];
    let _e167 = viewDepth;
    opticalDepth = (max(_e165, 0f) * _e167);
    let _e169 = fogType_1;
    if (_e169 == 2i) {
        let _e171 = opticalDepth;
        return clamp((1f - exp(-(_e171))), 0f, 1f);
    }
    let _e176 = opticalDepth;
    let _e177 = opticalDepth;
    return clamp((1f - exp(-((_e176 * _e177)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e140 = (*rgb);
    let _e143 = unnamed.worldLightParams[0u];
    boosted = (_e140 * _e143);
    let _e146 = boosted[0u];
    let _e148 = boosted[1u];
    let _e150 = boosted[2u];
    peak = max(_e146, max(_e148, _e150));
    let _e153 = peak;
    if (_e153 > 1f) {
        let _e155 = peak;
        let _e156 = boosted;
        boosted = (_e156 / vec3(_e155));
    }
    let _e159 = boosted;
    return _e159;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e141 = (*c);
    (*c) = max(_e141, vec3<f32>(0f, 0f, 0f));
    let _e143 = (*c);
    cutoff = (_e143 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e145 = (*c);
    lo = (_e145 / vec3(12.92f));
    let _e148 = (*c);
    hi = pow(((_e148 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e153 = hi;
    let _e154 = lo;
    let _e155 = cutoff;
    return mix(_e153, _e154, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e155));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e143 = (*role);
    let _e145 = (*role);
    let _e150 = unnamed.packed_indices[(_e143 / 4u)][(_e145 % 4u)];
    let _e153 = (*role);
    let _e155 = (*role);
    let _e160 = unnamed.packed_indices[(_e153 / 4u)][(_e155 % 4u)];
    let _e165 = (*uv);
    let _e166 = textureSample(wired_bindless_images[(_e150 & 4095u)], wired_bindless_samplers[((_e160 >> bitcast<u32>(12i)) & 255u)], _e165);
    c_1 = _e166;
    let _e167 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e167))) == 0i) {
        let _e172 = c_1;
        param_5 = _e172.xyz;
        let _e174 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e174.x;
        c_1[1u] = _e174.y;
        c_1[2u] = _e174.z;
    }
    let _e181 = (*slot);
    if (lightmap_slot == (_e181 + 1i)) {
        let _e184 = c_1;
        param_6 = _e184.xyz;
        let _e186 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e186.x;
        c_1[1u] = _e186.y;
        c_1[2u] = _e186.z;
    }
    let _e193 = c_1;
    return _e193;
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

    let _e205 = (*lower);
    lo_1 = _e205.xyz;
    let _e207 = (*upper);
    hi_1 = _e207.xyz;
    let _e209 = (*ray);
    let _e212 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e209)) / max(abs(_e212), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e216 = lo_1;
    let _e217 = (*eye);
    let _e219 = inv;
    a = ((_e216 - _e217) * _e219);
    let _e221 = hi_1;
    let _e222 = (*eye);
    let _e224 = inv;
    b = ((_e221 - _e222) * _e224);
    let _e226 = a;
    let _e227 = b;
    nearT = min(_e226, _e227);
    let _e229 = a;
    let _e230 = b;
    farT = max(_e229, _e230);
    let _e233 = nearT[0u];
    let _e235 = nearT[1u];
    let _e237 = nearT[2u];
    enter = max(0f, max(_e233, max(_e235, _e237)));
    let _e242 = farT[0u];
    let _e244 = farT[1u];
    let _e246 = farT[2u];
    leave = min(1f, min(_e242, min(_e244, _e246)));
    let _e250 = leave;
    let _e251 = enter;
    if (_e250 <= _e251) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e254 = (*lower)[3u];
    let _e256 = scale;
    p = floor((vec4(_e254) / _e256));
    let _e260 = (*upper)[3u];
    let _e262 = scale;
    q = floor((vec4(_e260) / _e262));
    let _e265 = p;
    let _e266 = p;
    p = ((_e265 - (floor((_e266 / vec4(64f))) * 64f)) / vec4(63f));
    let _e274 = q;
    let _e275 = q;
    q = ((_e274 - (floor((_e275 / vec4(64f))) * 64f)) / vec4(63f));
    let _e283 = hi_1;
    let _e284 = lo_1;
    extent = ((_e283 - _e284) + vec3<f32>(0f, 0f, 128f));
    let _e287 = lo_1;
    let _e288 = p;
    let _e290 = extent;
    lightA = (_e287 + (_e288.xyz * _e290));
    let _e293 = lo_1;
    let _e294 = q;
    let _e296 = extent;
    lightB = (_e293 + (_e294.xyz * _e296));
    let _e300 = hi_1[2u];
    let _e302 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e300 - _e302) * 0.4f)));
    let _e307 = (*ray);
    distanceToSurface = max(length(_e307), 0.0001f);
    let _e310 = (*ray);
    let _e311 = distanceToSurface;
    direction = (_e310 / vec3(_e311));
    let _e314 = leave;
    let _e315 = enter;
    strideT = ((_e314 - _e315) * 0.25f);
    let _e318 = distanceToSurface;
    let _e319 = strideT;
    let _e321 = (*extinction);
    stepStops = ((_e318 * _e319) * _e321);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e323 = lo_1;
    let _e324 = (*lamp);
    let _e327 = (*lamp)[3u];
    gridLo = max(_e323, (_e324.xyz - vec3(_e327)));
    let _e331 = hi_1;
    let _e332 = (*lamp);
    let _e335 = (*lamp)[3u];
    gridHi = min(_e331, (_e332.xyz + vec3(_e335)));
    let _e339 = gridHi;
    let _e340 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e339 - _e340), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e344 = i;
        if (_e344 < 4i) {
            let _e346 = (*eye);
            let _e347 = (*ray);
            let _e348 = enter;
            let _e349 = i;
            let _e352 = strideT;
            pos = (_e346 + (_e347 * (_e348 + ((f32(_e349) + 0.5f) * _e352))));
            let _e358 = hi_1[2u];
            let _e360 = pos[2u];
            height = max((_e358 - _e360), 0f);
            let _e363 = pos;
            fold = sin(dot(_e363, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e366 = fold;
            let _e367 = pos;
            let _e369 = fold;
            strata = (_e366 * sin((dot(_e367, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e369)));
            let _e373 = height;
            let _e374 = strata;
            layer = max(0f, (_e373 * (1f + (0.32f * _e374))));
            let _e379 = edge;
            let _e380 = layer;
            let _e382 = height;
            let _e388 = strata;
            density = ((smoothstep(0f, _e379, _e380) * (0.78f + (0.42f * min((_e382 / 64f), 1f)))) * (1f + (0.22f * _e388)));
            let _e392 = transmission;
            let _e393 = stepStops;
            let _e395 = density;
            nextT = (_e392 * exp2((-(_e393) * _e395)));
            let _e399 = lightA;
            let _e400 = pos;
            da = (_e399 - _e400);
            let _e402 = lightB;
            let _e403 = pos;
            db = (_e402 - _e403);
            let _e405 = da;
            let _e406 = da;
            fallA = (16384f / (16384f + dot(_e405, _e406)));
            let _e410 = db;
            let _e411 = db;
            fallB = (16384f / (16384f + dot(_e410, _e411)));
            let _e416 = p[3u];
            let _e417 = fallA;
            let _e419 = direction;
            let _e420 = da;
            let _e423 = fallA;
            let _e430 = q[3u];
            let _e431 = fallB;
            let _e433 = direction;
            let _e434 = db;
            let _e437 = fallB;
            direct = (((_e416 * _e417) * (1f + (((0.65f * dot(_e419, _e420)) * sqrt(_e423)) / 128f))) + ((_e430 * _e431) * (1f + (((0.65f * dot(_e433, _e434)) * sqrt(_e437)) / 128f))));
            let _e445 = p[3u];
            let _e447 = q[3u];
            let _e451 = direct;
            source = ((1f - (0.12f * max(_e445, _e447))) + (1.1f * _e451));
            let _e454 = transmission;
            let _e455 = nextT;
            let _e457 = source;
            let _e459 = scatter;
            scatter = (_e459 + ((_e454 - _e455) * _e457));
            let _e461 = (*lamp);
            let _e463 = pos;
            toLamp = (_e461.xyz - _e463);
            let _e465 = toLamp;
            let _e466 = toLamp;
            d2_ = dot(_e465, _e466);
            let _e469 = (*lamp)[3u];
            let _e470 = (_e469 > 0f);
            phi_833_ = _e470;
            if _e470 {
                let _e471 = d2_;
                let _e473 = (*lamp)[3u];
                let _e475 = (*lamp)[3u];
                phi_833_ = (_e471 < (_e473 * _e475));
            }
            let _e479 = phi_833_;
            if _e479 {
                let _e480 = pos;
                let _e481 = gridLo;
                let _e483 = gridScale;
                uv_1 = clamp((((_e480 - _e481) * _e483) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e487 = uv_1;
                cell = min(floor(_e487), vec3<f32>(6f, 6f, 1f));
                let _e490 = uv_1;
                let _e491 = cell;
                w = (_e490 - _e491);
                let _e494 = cell[0u];
                x = i32(_e494);
                let _e496 = x;
                if (_e496 < 4i) {
                    let _e498 = x;
                    let _e501 = (*maskA)[(_e498 & 3i)];
                    local = _e501;
                } else {
                    let _e502 = x;
                    let _e505 = (*maskB)[(_e502 & 3i)];
                    local = _e505;
                }
                let _e506 = local;
                a0_ = _e506;
                let _e507 = x;
                if (_e507 < 3i) {
                    let _e509 = x;
                    let _e513 = (*maskA)[((_e509 + 1i) & 3i)];
                    local_1 = _e513;
                } else {
                    let _e514 = x;
                    let _e518 = (*maskB)[((_e514 + 1i) & 3i)];
                    local_1 = _e518;
                }
                let _e519 = local_1;
                a1_ = _e519;
                let _e520 = a0_;
                let _e521 = a1_;
                let _e522 = a0_;
                let _e523 = a1_;
                let _e526 = cell[1u];
                let _e529 = cell[2u];
                packedBits = ((vec4<f32>(_e520, _e521, _e522, _e523) * exp2((-(_e526) - (8f * _e529)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e535 = packedBits;
                bits = floor(_e535);
                let _e537 = bits;
                shifted = floor((_e537 * 0.5f));
                let _e540 = bits;
                let _e541 = shifted;
                let _e544 = shifted;
                let _e545 = shifted;
                let _e551 = w[1u];
                vis = mix((_e540 - (_e541 * 2f)), (_e544 - (floor((_e545 * 0.5f)) * 2f)), vec4(_e551));
                let _e554 = vis;
                let _e556 = vis;
                let _e559 = w[0u];
                slices = mix(_e554.xz, _e556.yw, vec2(_e559));
                let _e563 = slices[0u];
                let _e565 = slices[1u];
                let _e567 = w[2u];
                visibility = mix(_e563, _e565, _e567);
                let _e569 = d2_;
                let _e571 = (*lamp)[3u];
                let _e573 = (*lamp)[3u];
                radial = (1f - (_e569 / (_e571 * _e573)));
                let _e577 = direction;
                let _e578 = toLamp;
                let _e580 = d2_;
                mu = (dot(_e577, _e578) / sqrt((_e580 + 64f)));
                let _e584 = mu;
                denom = (1.2025f - (0.9f * _e584));
                let _e587 = denom;
                let _e588 = denom;
                phase = (0.7975f / (_e587 * sqrt(_e588)));
                let _e592 = transmission;
                let _e593 = nextT;
                let _e595 = visibility;
                let _e597 = radial;
                let _e599 = radial;
                let _e601 = phase;
                let _e603 = shaft;
                shaft = (_e603 + (((((_e592 - _e593) * _e595) * _e597) * _e599) * _e601));
            }
            let _e605 = nextT;
            transmission = _e605;
            continue;
        } else {
            break;
        }
        continuing {
            let _e606 = i;
            i = (_e606 + 1i);
        }
    }
    let _e608 = transmission;
    let _e609 = scatter;
    let _e610 = shaft;
    return vec3<f32>(_e608, _e609, _e610);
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
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: vec4<f32>;
    var phi_1153_: bool;

    let _e163 = unnamed.fogEyeT[3u];
    if (_e163 > 0f) {
        let _e165 = fog_tex_coord_1;
        let _e167 = unnamed.fogEyeT;
        let _e171 = unnamed.fogEyeT;
        param_7 = _e171.xyz;
        param_8 = (_e165 - _e167.xyz);
        let _e174 = unnamed.fogDistanceVector;
        param_9 = _e174;
        let _e176 = unnamed.fogDepthVector;
        param_10 = _e176;
        let _e179 = unnamed.fogEyeT[3u];
        param_11 = _e179;
        let _e181 = unnamed.fogLamp;
        param_12 = _e181;
        let _e183 = unnamed.fogMaskA;
        param_13 = _e183;
        let _e185 = unnamed.fogMaskB;
        param_14 = _e185;
        let _e186 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e186;
        let _e188 = transfer[0u];
        opacity = (1f - _e188);
        let _e191 = unnamed.fogColor;
        let _e194 = transfer[1u];
        let _e197 = unnamed.fogRgb;
        let _e200 = transfer[2u];
        let _e203 = opacity;
        let _e206 = (((_e191.xyz * _e194) + (_e197.xyz * _e200)) / vec3(max(_e203, 0.000001f)));
        let _e207 = opacity;
        let _e210 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e206.x, _e206.y, _e206.z, (_e207 * _e210));
    } else {
        let _e219 = unnamed.packed_indices[0i][3u];
        let _e225 = unnamed.packed_indices[0i][3u];
        let _e230 = fog_tex_coord_1;
        let _e232 = textureSample(wired_bindless_images[(_e219 & 4095u)], wired_bindless_samplers[((_e225 >> bitcast<u32>(12i)) & 255u)], _e230.xy);
        let _e234 = unnamed.fogColor;
        fog = (_e232 * _e234);
    }
    param_15 = 0u;
    let _e236 = frag_tex_coord0_1;
    param_16 = _e236;
    param_17 = 0i;
    let _e237 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e237;
    let _e238 = sampledColor0_;
    let _e240 = unnamed.ent_color0_;
    color0_ = (_e238 * _e240);
    let _e242 = color0_;
    base = _e242;
    if override_type_3_3 {
        let _e244 = color0_[3u];
        if (_e244 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e247 = color0_[3u];
            if (_e247 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_5 {
                let _e250 = color0_[3u];
                if (_e250 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e252 = color0_;
    base = _e252;
    phi_1153_ = override_type_3_6;
    if override_type_3_6 {
        let _e254 = unnamed.worldLightParams;
        phi_1153_ = any((_e254.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e259 = phi_1153_;
    if _e259 {
        let _e262 = unnamed.worldLightParams[1u];
        wetness = clamp(_e262, 0f, 1f);
        let _e266 = unnamed.worldLightParams[2u];
        frost = clamp(_e266, 0f, 1f);
        let _e268 = base;
        luminance = dot(_e268.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e271 = wetness;
        let _e273 = base;
        let _e275 = (_e273.xyz * mix(1f, 0.82f, _e271));
        base[0u] = _e275.x;
        base[1u] = _e275.y;
        base[2u] = _e275.z;
        let _e282 = base;
        let _e284 = luminance;
        let _e286 = luminance;
        let _e288 = luminance;
        let _e290 = frost;
        let _e293 = mix(_e282.xyz, vec3<f32>((_e284 * 0.88f), (_e286 * 0.94f), _e288), vec3((_e290 * 0.55f)));
        base[0u] = _e293.x;
        base[1u] = _e293.y;
        base[2u] = _e293.z;
    }
    let _e302 = unnamed.materialFactors[0u];
    if (_e302 >= 0f) {
        let _e305 = unnamed.materialBaseColor;
        let _e306 = base;
        base = (_e306 * _e305);
    }
    let _e308 = color0_;
    let _e311 = unnamed.emissionRadiance;
    let _e314 = base;
    let _e316 = (_e314.xyz + (_e308.xyz * _e311.xyz));
    base[0u] = _e316.x;
    base[1u] = _e316.y;
    base[2u] = _e316.z;
    let _e323 = wired_advanced_fog_enabled_u0028_();
    if _e323 {
        let _e324 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e324;
        if override_type_3_7 {
            let _e325 = fogAmount;
            let _e327 = base;
            let _e329 = (_e327.xyz * (1f - _e325));
            base[0u] = _e329.x;
            base[1u] = _e329.y;
            base[2u] = _e329.z;
        } else {
            if override_type_3_8 {
                let _e336 = fogAmount;
                let _e338 = base;
                base = (_e338 * (1f - _e336));
            } else {
                if override_type_3_9 {
                    let _e340 = fogAmount;
                    let _e343 = base[3u];
                    base[3u] = (_e343 * (1f - _e340));
                } else {
                    let _e346 = base;
                    let _e349 = unnamed.advancedFogColorDensity;
                    let _e351 = fogAmount;
                    let _e353 = mix(_e346.xyz, _e349.xyz, vec3(_e351));
                    base[0u] = _e353.x;
                    base[1u] = _e353.y;
                    base[2u] = _e353.z;
                }
            }
        }
    } else {
        if override_type_3_10 {
            let _e360 = base;
            let _e363 = fog[3u];
            let _e365 = (_e360.xyz * (1f - _e363));
            base[0u] = _e365.x;
            base[1u] = _e365.y;
            base[2u] = _e365.z;
        } else {
            if override_type_3_11 {
                let _e372 = base;
                let _e374 = fog[3u];
                base = (_e372 * (1f - _e374));
            } else {
                if override_type_3_12 {
                    let _e378 = base[3u];
                    let _e380 = fog[3u];
                    base[3u] = (_e378 * (1f - _e380));
                } else {
                    let _e384 = base;
                    let _e385 = fog;
                    let _e387 = fog[3u];
                    base = mix(_e384, _e385, vec4(_e387));
                }
            }
        }
    }
    if override_type_3_13 {
        let _e391 = base[3u];
        if (_e391 == 0f) {
            discard;
        }
    } else {
        if override_type_3_14 {
            let _e393 = base;
            let _e395 = base;
            if (dot(_e393.xyz, _e395.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e399 = base;
    out_color = _e399;
    let _e401 = color0_[3u];
    param_18 = _e401;
    let _e402 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_18));
    param_19 = _e402;
    let _e403 = base;
    param_20 = _e403;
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
