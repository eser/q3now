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
@id(10) override acff: i32 = 0i;
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_15: bool = (discard_mode == 1i);
override override_type_3_16: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_90_: bool;

    let _e144 = (*value);
    let _e145 = (*value);
    let _e147 = all((_e144 == _e145));
    phi_90_ = _e147;
    if _e147 {
        let _e148 = (*value);
        phi_90_ = all((abs(_e148) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e153 = phi_90_;
    return _e153;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_75_: bool;

    let _e144 = (*value_1);
    let _e145 = (*value_1);
    let _e147 = all((_e144 == _e145));
    phi_75_ = _e147;
    if _e147 {
        let _e148 = (*value_1);
        phi_75_ = all((abs(_e148) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e153 = phi_75_;
    return _e153;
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
    let _e155 = temporalOutcome_1;
    let _e156 = (_e155 != 1u);
    phi_114_ = _e156;
    if !(_e156) {
        let _e158 = temporalCurrentClip_1;
        param = _e158;
        let _e159 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_114_ = !(_e159);
    }
    let _e162 = phi_114_;
    phi_123_ = _e162;
    if !(_e162) {
        let _e164 = temporalPreviousClip_1;
        param_1 = _e164;
        let _e165 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_123_ = !(_e165);
    }
    let _e168 = phi_123_;
    phi_133_ = _e168;
    if !(_e168) {
        let _e171 = temporalCurrentClip_1[3u];
        phi_133_ = (_e171 <= 0.000001f);
    }
    let _e174 = phi_133_;
    phi_140_ = _e174;
    if !(_e174) {
        let _e177 = temporalPreviousClip_1[3u];
        phi_140_ = (_e177 <= 0.000001f);
    }
    let _e180 = phi_140_;
    if _e180 {
        return;
    }
    let _e181 = temporalCurrentClip_1;
    let _e184 = temporalCurrentClip_1[3u];
    currentNdc = (_e181.xy / vec2(_e184));
    let _e187 = temporalPreviousClip_1;
    let _e190 = temporalPreviousClip_1[3u];
    previousNdc = (_e187.xy / vec2(_e190));
    let _e193 = currentNdc;
    param_2 = _e193;
    let _e194 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e195 = !(_e194);
    phi_169_ = _e195;
    if !(_e195) {
        let _e197 = previousNdc;
        param_3 = _e197;
        let _e198 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_169_ = !(_e198);
    }
    let _e201 = phi_169_;
    if _e201 {
        return;
    }
    let _e202 = currentNdc;
    currentUv = ((_e202 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e205 = previousNdc;
    previousUv = ((_e205 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e208 = currentUv;
    let _e209 = previousUv;
    velocity = (_e208 - _e209);
    let _e211 = velocity;
    param_4 = _e211;
    let _e212 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e212) {
        return;
    }
    let _e214 = velocity;
    out_temporal_velocity = _e214;
    let _e215 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e215, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e146 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e146 + 0.5f));
    let _e151 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e153 = fogType;
    let _e156 = fogType;
    return (((_e151 > 0.5f) && (_e153 >= 1i)) && (_e156 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e146 = wired_advanced_fog_enabled_u0028_();
    if !(_e146) {
        return 0f;
    }
    let _e149 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e149, 0.000001f));
    let _e154 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e154 + 0.5f));
    let _e157 = fogType_1;
    if (_e157 == 1i) {
        let _e161 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e161 <= 0f) {
            return 0f;
        }
        let _e163 = viewDepth;
        let _e166 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e163 / _e166), 0f, 1f);
    }
    let _e171 = unnamed.advancedFogColorDensity[3u];
    let _e173 = viewDepth;
    opticalDepth = (max(_e171, 0f) * _e173);
    let _e175 = fogType_1;
    if (_e175 == 2i) {
        let _e177 = opticalDepth;
        return clamp((1f - exp(-(_e177))), 0f, 1f);
    }
    let _e182 = opticalDepth;
    let _e183 = opticalDepth;
    return clamp((1f - exp(-((_e182 * _e183)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e146 = (*rgb);
    let _e149 = unnamed.worldLightParams[0u];
    boosted = (_e146 * _e149);
    let _e152 = boosted[0u];
    let _e154 = boosted[1u];
    let _e156 = boosted[2u];
    peak = max(_e152, max(_e154, _e156));
    let _e159 = peak;
    if (_e159 > 1f) {
        let _e161 = peak;
        let _e162 = boosted;
        boosted = (_e162 / vec3(_e161));
    }
    let _e165 = boosted;
    return _e165;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e147 = (*c);
    (*c) = max(_e147, vec3<f32>(0f, 0f, 0f));
    let _e149 = (*c);
    cutoff = (_e149 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e151 = (*c);
    lo = (_e151 / vec3(12.92f));
    let _e154 = (*c);
    hi = pow(((_e154 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e159 = hi;
    let _e160 = lo;
    let _e161 = cutoff;
    return mix(_e159, _e160, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e161));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e149 = (*role);
    let _e151 = (*role);
    let _e156 = unnamed.packed_indices[(_e149 / 4u)][(_e151 % 4u)];
    let _e159 = (*role);
    let _e161 = (*role);
    let _e166 = unnamed.packed_indices[(_e159 / 4u)][(_e161 % 4u)];
    let _e171 = (*uv);
    let _e172 = textureSample(wired_bindless_images[(_e156 & 4095u)], wired_bindless_samplers[((_e166 >> bitcast<u32>(12i)) & 255u)], _e171);
    c_1 = _e172;
    let _e173 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e173))) == 0i) {
        let _e178 = c_1;
        param_5 = _e178.xyz;
        let _e180 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e180.x;
        c_1[1u] = _e180.y;
        c_1[2u] = _e180.z;
    }
    let _e187 = (*slot);
    if (lightmap_slot == (_e187 + 1i)) {
        let _e190 = c_1;
        param_6 = _e190.xyz;
        let _e192 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e192.x;
        c_1[1u] = _e192.y;
        c_1[2u] = _e192.z;
    }
    let _e199 = c_1;
    return _e199;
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

    let _e211 = (*lower);
    lo_1 = _e211.xyz;
    let _e213 = (*upper);
    hi_1 = _e213.xyz;
    let _e215 = (*ray);
    let _e218 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e215)) / max(abs(_e218), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e222 = lo_1;
    let _e223 = (*eye);
    let _e225 = inv;
    a = ((_e222 - _e223) * _e225);
    let _e227 = hi_1;
    let _e228 = (*eye);
    let _e230 = inv;
    b = ((_e227 - _e228) * _e230);
    let _e232 = a;
    let _e233 = b;
    nearT = min(_e232, _e233);
    let _e235 = a;
    let _e236 = b;
    farT = max(_e235, _e236);
    let _e239 = nearT[0u];
    let _e241 = nearT[1u];
    let _e243 = nearT[2u];
    enter = max(0f, max(_e239, max(_e241, _e243)));
    let _e248 = farT[0u];
    let _e250 = farT[1u];
    let _e252 = farT[2u];
    leave = min(1f, min(_e248, min(_e250, _e252)));
    let _e256 = leave;
    let _e257 = enter;
    if (_e256 <= _e257) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e260 = (*lower)[3u];
    let _e262 = scale;
    p = floor((vec4(_e260) / _e262));
    let _e266 = (*upper)[3u];
    let _e268 = scale;
    q = floor((vec4(_e266) / _e268));
    let _e271 = p;
    let _e272 = p;
    p = ((_e271 - (floor((_e272 / vec4(64f))) * 64f)) / vec4(63f));
    let _e280 = q;
    let _e281 = q;
    q = ((_e280 - (floor((_e281 / vec4(64f))) * 64f)) / vec4(63f));
    let _e289 = hi_1;
    let _e290 = lo_1;
    extent = ((_e289 - _e290) + vec3<f32>(0f, 0f, 128f));
    let _e293 = lo_1;
    let _e294 = p;
    let _e296 = extent;
    lightA = (_e293 + (_e294.xyz * _e296));
    let _e299 = lo_1;
    let _e300 = q;
    let _e302 = extent;
    lightB = (_e299 + (_e300.xyz * _e302));
    let _e306 = hi_1[2u];
    let _e308 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e306 - _e308) * 0.4f)));
    let _e313 = (*ray);
    distanceToSurface = max(length(_e313), 0.0001f);
    let _e316 = (*ray);
    let _e317 = distanceToSurface;
    direction = (_e316 / vec3(_e317));
    let _e320 = leave;
    let _e321 = enter;
    strideT = ((_e320 - _e321) * 0.25f);
    let _e324 = distanceToSurface;
    let _e325 = strideT;
    let _e327 = (*extinction);
    stepStops = ((_e324 * _e325) * _e327);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e329 = lo_1;
    let _e330 = (*lamp);
    let _e333 = (*lamp)[3u];
    gridLo = max(_e329, (_e330.xyz - vec3(_e333)));
    let _e337 = hi_1;
    let _e338 = (*lamp);
    let _e341 = (*lamp)[3u];
    gridHi = min(_e337, (_e338.xyz + vec3(_e341)));
    let _e345 = gridHi;
    let _e346 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e345 - _e346), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e350 = i;
        if (_e350 < 4i) {
            let _e352 = (*eye);
            let _e353 = (*ray);
            let _e354 = enter;
            let _e355 = i;
            let _e358 = strideT;
            pos = (_e352 + (_e353 * (_e354 + ((f32(_e355) + 0.5f) * _e358))));
            let _e364 = hi_1[2u];
            let _e366 = pos[2u];
            height = max((_e364 - _e366), 0f);
            let _e369 = pos;
            fold = sin(dot(_e369, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e372 = fold;
            let _e373 = pos;
            let _e375 = fold;
            strata = (_e372 * sin((dot(_e373, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e375)));
            let _e379 = height;
            let _e380 = strata;
            layer = max(0f, (_e379 * (1f + (0.32f * _e380))));
            let _e385 = edge;
            let _e386 = layer;
            let _e388 = height;
            let _e394 = strata;
            density = ((smoothstep(0f, _e385, _e386) * (0.78f + (0.42f * min((_e388 / 64f), 1f)))) * (1f + (0.22f * _e394)));
            let _e398 = transmission;
            let _e399 = stepStops;
            let _e401 = density;
            nextT = (_e398 * exp2((-(_e399) * _e401)));
            let _e405 = lightA;
            let _e406 = pos;
            da = (_e405 - _e406);
            let _e408 = lightB;
            let _e409 = pos;
            db = (_e408 - _e409);
            let _e411 = da;
            let _e412 = da;
            fallA = (16384f / (16384f + dot(_e411, _e412)));
            let _e416 = db;
            let _e417 = db;
            fallB = (16384f / (16384f + dot(_e416, _e417)));
            let _e422 = p[3u];
            let _e423 = fallA;
            let _e425 = direction;
            let _e426 = da;
            let _e429 = fallA;
            let _e436 = q[3u];
            let _e437 = fallB;
            let _e439 = direction;
            let _e440 = db;
            let _e443 = fallB;
            direct = (((_e422 * _e423) * (1f + (((0.65f * dot(_e425, _e426)) * sqrt(_e429)) / 128f))) + ((_e436 * _e437) * (1f + (((0.65f * dot(_e439, _e440)) * sqrt(_e443)) / 128f))));
            let _e451 = p[3u];
            let _e453 = q[3u];
            let _e457 = direct;
            source = ((1f - (0.12f * max(_e451, _e453))) + (1.1f * _e457));
            let _e460 = transmission;
            let _e461 = nextT;
            let _e463 = source;
            let _e465 = scatter;
            scatter = (_e465 + ((_e460 - _e461) * _e463));
            let _e467 = (*lamp);
            let _e469 = pos;
            toLamp = (_e467.xyz - _e469);
            let _e471 = toLamp;
            let _e472 = toLamp;
            d2_ = dot(_e471, _e472);
            let _e475 = (*lamp)[3u];
            let _e476 = (_e475 > 0f);
            phi_790_ = _e476;
            if _e476 {
                let _e477 = d2_;
                let _e479 = (*lamp)[3u];
                let _e481 = (*lamp)[3u];
                phi_790_ = (_e477 < (_e479 * _e481));
            }
            let _e485 = phi_790_;
            if _e485 {
                let _e486 = pos;
                let _e487 = gridLo;
                let _e489 = gridScale;
                uv_1 = clamp((((_e486 - _e487) * _e489) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e493 = uv_1;
                cell = min(floor(_e493), vec3<f32>(6f, 6f, 1f));
                let _e496 = uv_1;
                let _e497 = cell;
                w = (_e496 - _e497);
                let _e500 = cell[0u];
                x = i32(_e500);
                let _e502 = x;
                if (_e502 < 4i) {
                    let _e504 = x;
                    let _e507 = (*maskA)[(_e504 & 3i)];
                    local = _e507;
                } else {
                    let _e508 = x;
                    let _e511 = (*maskB)[(_e508 & 3i)];
                    local = _e511;
                }
                let _e512 = local;
                a0_ = _e512;
                let _e513 = x;
                if (_e513 < 3i) {
                    let _e515 = x;
                    let _e519 = (*maskA)[((_e515 + 1i) & 3i)];
                    local_1 = _e519;
                } else {
                    let _e520 = x;
                    let _e524 = (*maskB)[((_e520 + 1i) & 3i)];
                    local_1 = _e524;
                }
                let _e525 = local_1;
                a1_ = _e525;
                let _e526 = a0_;
                let _e527 = a1_;
                let _e528 = a0_;
                let _e529 = a1_;
                let _e532 = cell[1u];
                let _e535 = cell[2u];
                packedBits = ((vec4<f32>(_e526, _e527, _e528, _e529) * exp2((-(_e532) - (8f * _e535)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e541 = packedBits;
                bits = floor(_e541);
                let _e543 = bits;
                shifted = floor((_e543 * 0.5f));
                let _e546 = bits;
                let _e547 = shifted;
                let _e550 = shifted;
                let _e551 = shifted;
                let _e557 = w[1u];
                vis = mix((_e546 - (_e547 * 2f)), (_e550 - (floor((_e551 * 0.5f)) * 2f)), vec4(_e557));
                let _e560 = vis;
                let _e562 = vis;
                let _e565 = w[0u];
                slices = mix(_e560.xz, _e562.yw, vec2(_e565));
                let _e569 = slices[0u];
                let _e571 = slices[1u];
                let _e573 = w[2u];
                visibility = mix(_e569, _e571, _e573);
                let _e575 = d2_;
                let _e577 = (*lamp)[3u];
                let _e579 = (*lamp)[3u];
                radial = (1f - (_e575 / (_e577 * _e579)));
                let _e583 = direction;
                let _e584 = toLamp;
                let _e586 = d2_;
                mu = (dot(_e583, _e584) / sqrt((_e586 + 64f)));
                let _e590 = mu;
                denom = (1.2025f - (0.9f * _e590));
                let _e593 = denom;
                let _e594 = denom;
                phase = (0.7975f / (_e593 * sqrt(_e594)));
                let _e598 = transmission;
                let _e599 = nextT;
                let _e601 = visibility;
                let _e603 = radial;
                let _e605 = radial;
                let _e607 = phase;
                let _e609 = shaft;
                shaft = (_e609 + (((((_e598 - _e599) * _e601) * _e603) * _e605) * _e607));
            }
            let _e611 = nextT;
            transmission = _e611;
            continue;
        } else {
            break;
        }
        continuing {
            let _e612 = i;
            i = (_e612 + 1i);
        }
    }
    let _e614 = transmission;
    let _e615 = scatter;
    let _e616 = shaft;
    return vec3<f32>(_e614, _e615, _e616);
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
    var fogAmount: f32;
    var param_27: f32;
    var param_28: vec4<f32>;
    var phi_1356_: bool;

    let _e196 = unnamed.fogEyeT[3u];
    if (_e196 > 0f) {
        let _e198 = fog_tex_coord_1;
        let _e200 = unnamed.fogEyeT;
        let _e204 = unnamed.fogEyeT;
        param_7 = _e204.xyz;
        param_8 = (_e198 - _e200.xyz);
        let _e207 = unnamed.fogDistanceVector;
        param_9 = _e207;
        let _e209 = unnamed.fogDepthVector;
        param_10 = _e209;
        let _e212 = unnamed.fogEyeT[3u];
        param_11 = _e212;
        let _e214 = unnamed.fogLamp;
        param_12 = _e214;
        let _e216 = unnamed.fogMaskA;
        param_13 = _e216;
        let _e218 = unnamed.fogMaskB;
        param_14 = _e218;
        let _e219 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_7), (&param_8), (&param_9), (&param_10), (&param_11), (&param_12), (&param_13), (&param_14));
        transfer = _e219;
        let _e221 = transfer[0u];
        opacity = (1f - _e221);
        let _e224 = unnamed.fogColor;
        let _e227 = transfer[1u];
        let _e230 = unnamed.fogRgb;
        let _e233 = transfer[2u];
        let _e236 = opacity;
        let _e239 = (((_e224.xyz * _e227) + (_e230.xyz * _e233)) / vec3(max(_e236, 0.000001f)));
        let _e240 = opacity;
        let _e243 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e239.x, _e239.y, _e239.z, (_e240 * _e243));
    } else {
        let _e252 = unnamed.packed_indices[0i][3u];
        let _e258 = unnamed.packed_indices[0i][3u];
        let _e263 = fog_tex_coord_1;
        let _e265 = textureSample(wired_bindless_images[(_e252 & 4095u)], wired_bindless_samplers[((_e258 >> bitcast<u32>(12i)) & 255u)], _e263.xy);
        let _e267 = unnamed.fogColor;
        fog = (_e265 * _e267);
    }
    let _e269 = frag_color0In_1;
    param_15 = _e269.xyz;
    let _e271 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e273 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e271.x, _e271.y, _e271.z, _e273);
    let _e278 = frag_color1In_1;
    param_16 = _e278.xyz;
    let _e280 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e282 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e280.x, _e280.y, _e280.z, _e282);
    let _e287 = frag_color2In_1;
    param_17 = _e287.xyz;
    let _e289 = sRGBToLinear_u0028_vf3_u003b((&param_17));
    let _e291 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e289.x, _e289.y, _e289.z, _e291);
    param_18 = 0u;
    let _e296 = frag_tex_coord0_1;
    param_19 = _e296;
    param_20 = 0i;
    let _e297 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e297;
    param_21 = 1u;
    let _e298 = frag_tex_coord1_1;
    param_22 = _e298;
    param_23 = 1i;
    let _e299 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e299;
    param_24 = 2u;
    let _e300 = frag_tex_coord2_1;
    param_25 = _e300;
    param_26 = 2i;
    let _e301 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_24), (&param_25), (&param_26));
    sampledColor2_ = _e301;
    let _e302 = sampledColor0_;
    let _e303 = frag_color0_;
    color0_ = (_e302 * _e303);
    if override_type_3_2 {
        let _e305 = sampledColor1_;
        let _e306 = frag_color1_;
        color1_ = (_e305 * _e306);
        let _e308 = sampledColor2_;
        let _e309 = frag_color2_;
        color2_ = (_e308 * _e309);
        let _e311 = color0_;
        let _e313 = color1_;
        let _e316 = color2_;
        let _e318 = ((_e311.xyz + _e313.xyz) + _e316.xyz);
        let _e320 = color0_[3u];
        let _e322 = color1_[3u];
        let _e325 = color2_[3u];
        base = vec4<f32>(_e318.x, _e318.y, _e318.z, ((_e320 * _e322) * _e325));
    } else {
        if override_type_3_3 {
            let _e331 = sampledColor1_;
            let _e332 = frag_color1_;
            color1_1 = (_e331 * _e332);
            let _e334 = sampledColor2_;
            let _e335 = frag_color2_;
            color2_1 = (_e334 * _e335);
            let _e338 = color0_[3u];
            let _e339 = color0_;
            color0_ = (_e339 * _e338);
            let _e342 = color1_1[3u];
            let _e343 = color1_1;
            color1_1 = (_e343 * _e342);
            let _e346 = color2_1[3u];
            let _e347 = color2_1;
            color2_1 = (_e347 * _e346);
            let _e349 = color0_;
            let _e351 = color1_1;
            let _e354 = color2_1;
            let _e356 = ((_e349.xyz + _e351.xyz) + _e354.xyz);
            let _e358 = color0_[3u];
            let _e360 = color1_1[3u];
            let _e363 = color2_1[3u];
            base = vec4<f32>(_e356.x, _e356.y, _e356.z, ((_e358 * _e360) * _e363));
        } else {
            if override_type_3_4 {
                let _e369 = sampledColor1_;
                let _e370 = frag_color1_;
                color1_2 = (_e369 * _e370);
                let _e372 = sampledColor2_;
                let _e373 = frag_color2_;
                color2_2 = (_e372 * _e373);
                let _e376 = color0_[3u];
                let _e378 = color0_;
                color0_ = (_e378 * (1f - _e376));
                let _e381 = color1_2[3u];
                let _e383 = color1_2;
                color1_2 = (_e383 * (1f - _e381));
                let _e386 = color2_2[3u];
                let _e388 = color2_2;
                color2_2 = (_e388 * (1f - _e386));
                let _e390 = color0_;
                let _e392 = color1_2;
                let _e395 = color2_2;
                let _e397 = ((_e390.xyz + _e392.xyz) + _e395.xyz);
                let _e399 = color0_[3u];
                let _e401 = color1_2[3u];
                let _e404 = color2_2[3u];
                base = vec4<f32>(_e397.x, _e397.y, _e397.z, ((_e399 * _e401) * _e404));
            } else {
                if override_type_3_5 {
                    let _e410 = sampledColor1_;
                    let _e411 = frag_color1_;
                    color1_3 = (_e410 * _e411);
                    let _e413 = sampledColor2_;
                    let _e414 = frag_color2_;
                    color2_3 = (_e413 * _e414);
                    let _e416 = color0_;
                    let _e417 = color1_3;
                    let _e419 = color1_3[3u];
                    let _e422 = color2_3;
                    let _e424 = color2_3[3u];
                    base = mix(mix(_e416, _e417, vec4(_e419)), _e422, vec4(_e424));
                } else {
                    if override_type_3_6 {
                        let _e427 = sampledColor1_;
                        let _e428 = frag_color1_;
                        color1_4 = (_e427 * _e428);
                        let _e430 = sampledColor2_;
                        let _e431 = frag_color2_;
                        color2_4 = (_e430 * _e431);
                        let _e433 = color2_4;
                        let _e434 = color1_4;
                        let _e435 = color0_;
                        let _e437 = color1_4[3u];
                        let _e441 = color2_4[3u];
                        base = mix(_e433, mix(_e434, _e435, vec4(_e437)), vec4(_e441));
                    } else {
                        if override_type_3_7 {
                            let _e444 = sampledColor1_;
                            let _e445 = frag_color1_;
                            color1_5 = (_e444 * _e445);
                            let _e447 = sampledColor2_;
                            let _e448 = frag_color2_;
                            color2_5 = (_e447 * _e448);
                            let _e450 = color2_5;
                            let _e452 = color2_5[3u];
                            let _e455 = color1_5;
                            let _e457 = color1_5[3u];
                            let _e461 = color0_;
                            base = (((_e450 + vec4(_e452)) * (_e455 + vec4(_e457))) * _e461);
                        } else {
                            let _e463 = sampledColor1_;
                            let _e464 = frag_color1_;
                            color1_6 = (_e463 * _e464);
                            let _e466 = sampledColor2_;
                            let _e467 = frag_color2_;
                            color2_6 = (_e466 * _e467);
                            let _e469 = color0_;
                            let _e471 = color1_6;
                            let _e474 = color2_6;
                            let _e476 = ((_e469.xyz * _e471.xyz) * _e474.xyz);
                            base[0u] = _e476.x;
                            base[1u] = _e476.y;
                            base[2u] = _e476.z;
                            let _e484 = color0_[3u];
                            let _e486 = color1_6[3u];
                            let _e489 = color2_6[3u];
                            base[3u] = ((_e484 * _e486) * _e489);
                        }
                    }
                }
            }
        }
    }
    phi_1356_ = override_type_3_8;
    if override_type_3_8 {
        let _e493 = unnamed.worldLightParams;
        phi_1356_ = any((_e493.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e498 = phi_1356_;
    if _e498 {
        let _e501 = unnamed.worldLightParams[1u];
        wetness = clamp(_e501, 0f, 1f);
        let _e505 = unnamed.worldLightParams[2u];
        frost = clamp(_e505, 0f, 1f);
        let _e507 = base;
        luminance = dot(_e507.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e510 = wetness;
        let _e512 = base;
        let _e514 = (_e512.xyz * mix(1f, 0.82f, _e510));
        base[0u] = _e514.x;
        base[1u] = _e514.y;
        base[2u] = _e514.z;
        let _e521 = base;
        let _e523 = luminance;
        let _e525 = luminance;
        let _e527 = luminance;
        let _e529 = frost;
        let _e532 = mix(_e521.xyz, vec3<f32>((_e523 * 0.88f), (_e525 * 0.94f), _e527), vec3((_e529 * 0.55f)));
        base[0u] = _e532.x;
        base[1u] = _e532.y;
        base[2u] = _e532.z;
    }
    let _e541 = unnamed.materialFactors[0u];
    if (_e541 >= 0f) {
        let _e544 = unnamed.materialBaseColor;
        let _e545 = base;
        base = (_e545 * _e544);
    }
    let _e547 = color0_;
    let _e550 = unnamed.emissionRadiance;
    let _e553 = base;
    let _e555 = (_e553.xyz + (_e547.xyz * _e550.xyz));
    base[0u] = _e555.x;
    base[1u] = _e555.y;
    base[2u] = _e555.z;
    let _e562 = wired_advanced_fog_enabled_u0028_();
    if _e562 {
        let _e563 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e563;
        if override_type_3_9 {
            let _e564 = fogAmount;
            let _e566 = base;
            let _e568 = (_e566.xyz * (1f - _e564));
            base[0u] = _e568.x;
            base[1u] = _e568.y;
            base[2u] = _e568.z;
        } else {
            if override_type_3_10 {
                let _e575 = fogAmount;
                let _e577 = base;
                base = (_e577 * (1f - _e575));
            } else {
                if override_type_3_11 {
                    let _e579 = fogAmount;
                    let _e582 = base[3u];
                    base[3u] = (_e582 * (1f - _e579));
                } else {
                    let _e585 = base;
                    let _e588 = unnamed.advancedFogColorDensity;
                    let _e590 = fogAmount;
                    let _e592 = mix(_e585.xyz, _e588.xyz, vec3(_e590));
                    base[0u] = _e592.x;
                    base[1u] = _e592.y;
                    base[2u] = _e592.z;
                }
            }
        }
    } else {
        if override_type_3_12 {
            let _e599 = base;
            let _e602 = fog[3u];
            let _e604 = (_e599.xyz * (1f - _e602));
            base[0u] = _e604.x;
            base[1u] = _e604.y;
            base[2u] = _e604.z;
        } else {
            if override_type_3_13 {
                let _e611 = base;
                let _e613 = fog[3u];
                base = (_e611 * (1f - _e613));
            } else {
                if override_type_3_14 {
                    let _e617 = base[3u];
                    let _e619 = fog[3u];
                    base[3u] = (_e617 * (1f - _e619));
                } else {
                    let _e623 = base;
                    let _e624 = fog;
                    let _e626 = fog[3u];
                    base = mix(_e623, _e624, vec4(_e626));
                }
            }
        }
    }
    if override_type_3_15 {
        let _e630 = base[3u];
        if (_e630 == 0f) {
            discard;
        }
    } else {
        if override_type_3_16 {
            let _e632 = base;
            let _e634 = base;
            if (dot(_e632.xyz, _e634.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e638 = base;
    out_color = _e638;
    param_27 = 1f;
    let _e639 = base;
    param_28 = _e639;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_27), (&param_28));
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
