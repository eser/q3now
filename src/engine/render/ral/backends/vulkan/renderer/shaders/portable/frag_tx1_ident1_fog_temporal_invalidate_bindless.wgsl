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
override override_type_6_: bool = (tex_mode == 1i);
override override_type_6_1: bool = (tex_mode == 2i);
override override_type_6_2: bool = (lightmap_slot != 0i);
override override_type_6_3: bool = (lightmap_slot != 0i);
override override_type_6_4: bool = (lightmap_slot == 1i);
override override_type_6_5: bool = (lightmap_slot == 2i);
@id(10) override acff: i32 = 0i;
override override_type_6_6: bool = (acff == 1i);
override override_type_6_7: bool = (acff == 2i);
override override_type_6_8: bool = (acff == 3i);
override override_type_6_9: bool = (acff == 1i);
override override_type_6_10: bool = (acff == 2i);
override override_type_6_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_12: bool = (discard_mode == 1i);
override override_type_6_13: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e151 = (*sceneColor)[0u];
    let _e153 = (*sceneColor)[1u];
    let _e155 = (*sceneColor)[2u];
    let _e160 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e151, max(_e153, _e155)), 0f, 1f), 0f, 0f, clamp(_e160, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e151 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e151 + 0.5f));
    let _e156 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e158 = fogType;
    let _e161 = fogType;
    return (((_e156 > 0.5f) && (_e158 >= 1i)) && (_e161 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e151 = wired_advanced_fog_enabled_u0028_();
    if !(_e151) {
        return 0f;
    }
    let _e154 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e154, 0.000001f));
    let _e159 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e159 + 0.5f));
    let _e162 = fogType_1;
    if (_e162 == 1i) {
        let _e166 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e166 <= 0f) {
            return 0f;
        }
        let _e168 = viewDepth;
        let _e171 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e168 / _e171), 0f, 1f);
    }
    let _e176 = unnamed.advancedFogColorDensity[3u];
    let _e178 = viewDepth;
    opticalDepth = (max(_e176, 0f) * _e178);
    let _e180 = fogType_1;
    if (_e180 == 2i) {
        let _e182 = opticalDepth;
        return clamp((1f - exp(-(_e182))), 0f, 1f);
    }
    let _e187 = opticalDepth;
    let _e188 = opticalDepth;
    return clamp((1f - exp(-((_e187 * _e188)))), 0f, 1f);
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

    let _e161 = (*hist)[1u];
    let _e162 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e161 * _e162) - 1f))));
    let _e169 = (*hist)[0u];
    raw = clamp(_e169, 0f, 1f);
    let _e171 = raw;
    let _e172 = raw;
    let _e176 = confidence;
    v = mix(1f, (_e171 * (0.35f + (0.65f * _e172))), _e176);
    let _e178 = (*tint);
    c = clamp(_e178, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e180 = c;
    let _e183 = v;
    let _e185 = c;
    let _e189 = v;
    let _e191 = c;
    let _e195 = v;
    bounce = (((((((((_e180 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e183) - (_e185 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e189) + (_e191 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e195);
    let _e197 = (*baked);
    light = dot(_e197, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e199 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e199)));
    let _e203 = weight;
    let _e205 = v;
    let _e207 = v;
    gain = (1f - (((0.72f * _e203) * _e205) * (1f - _e207)));
    let _e211 = gain;
    let _e212 = bounce;
    let _e213 = v;
    let _e216 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e212, vec3(_e213), vec3<f32>(1f, 1f, 1f)), vec3(_e216)) * _e211);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e151 = (*rgb);
    let _e154 = unnamed.worldLightParams[0u];
    boosted = (_e151 * _e154);
    let _e157 = boosted[0u];
    let _e159 = boosted[1u];
    let _e161 = boosted[2u];
    peak = max(_e157, max(_e159, _e161));
    let _e164 = peak;
    if (_e164 > 1f) {
        let _e166 = peak;
        let _e167 = boosted;
        boosted = (_e167 / vec3(_e166));
    }
    let _e170 = boosted;
    return _e170;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e152 = (*c_1);
    (*c_1) = max(_e152, vec3<f32>(0f, 0f, 0f));
    let _e154 = (*c_1);
    cutoff = (_e154 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e156 = (*c_1);
    lo = (_e156 / vec3(12.92f));
    let _e159 = (*c_1);
    hi = pow(((_e159 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e164 = hi;
    let _e165 = lo;
    let _e166 = cutoff;
    return mix(_e164, _e165, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e166));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e154 = (*role);
    let _e156 = (*role);
    let _e161 = unnamed.packed_indices[(_e154 / 4u)][(_e156 % 4u)];
    let _e164 = (*role);
    let _e166 = (*role);
    let _e171 = unnamed.packed_indices[(_e164 / 4u)][(_e166 % 4u)];
    let _e176 = (*uv);
    let _e177 = textureSample(wired_bindless_images[(_e161 & 4095u)], wired_bindless_samplers[((_e171 >> bitcast<u32>(12i)) & 255u)], _e176);
    c_2 = _e177;
    let _e178 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e178))) == 0i) {
        let _e183 = c_2;
        param = _e183.xyz;
        let _e185 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e185.x;
        c_2[1u] = _e185.y;
        c_2[2u] = _e185.z;
    }
    let _e192 = (*slot);
    if (lightmap_slot == (_e192 + 1i)) {
        let _e195 = c_2;
        param_1 = _e195.xyz;
        let _e197 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e197.x;
        c_2[1u] = _e197.y;
        c_2[2u] = _e197.z;
    }
    let _e204 = c_2;
    return _e204;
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
    var phi_679_: bool;

    let _e216 = (*lower);
    lo_1 = _e216.xyz;
    let _e218 = (*upper);
    hi_1 = _e218.xyz;
    let _e220 = (*ray);
    let _e223 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e220)) / max(abs(_e223), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e227 = lo_1;
    let _e228 = (*eye);
    let _e230 = inv;
    a = ((_e227 - _e228) * _e230);
    let _e232 = hi_1;
    let _e233 = (*eye);
    let _e235 = inv;
    b = ((_e232 - _e233) * _e235);
    let _e237 = a;
    let _e238 = b;
    nearT = min(_e237, _e238);
    let _e240 = a;
    let _e241 = b;
    farT = max(_e240, _e241);
    let _e244 = nearT[0u];
    let _e246 = nearT[1u];
    let _e248 = nearT[2u];
    enter = max(0f, max(_e244, max(_e246, _e248)));
    let _e253 = farT[0u];
    let _e255 = farT[1u];
    let _e257 = farT[2u];
    leave = min(1f, min(_e253, min(_e255, _e257)));
    let _e261 = leave;
    let _e262 = enter;
    if (_e261 <= _e262) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e265 = (*lower)[3u];
    let _e267 = scale;
    p = floor((vec4(_e265) / _e267));
    let _e271 = (*upper)[3u];
    let _e273 = scale;
    q = floor((vec4(_e271) / _e273));
    let _e276 = p;
    let _e277 = p;
    p = ((_e276 - (floor((_e277 / vec4(64f))) * 64f)) / vec4(63f));
    let _e285 = q;
    let _e286 = q;
    q = ((_e285 - (floor((_e286 / vec4(64f))) * 64f)) / vec4(63f));
    let _e294 = hi_1;
    let _e295 = lo_1;
    extent = ((_e294 - _e295) + vec3<f32>(0f, 0f, 128f));
    let _e298 = lo_1;
    let _e299 = p;
    let _e301 = extent;
    lightA = (_e298 + (_e299.xyz * _e301));
    let _e304 = lo_1;
    let _e305 = q;
    let _e307 = extent;
    lightB = (_e304 + (_e305.xyz * _e307));
    let _e311 = hi_1[2u];
    let _e313 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e311 - _e313) * 0.4f)));
    let _e318 = (*ray);
    distanceToSurface = max(length(_e318), 0.0001f);
    let _e321 = (*ray);
    let _e322 = distanceToSurface;
    direction = (_e321 / vec3(_e322));
    let _e325 = leave;
    let _e326 = enter;
    strideT = ((_e325 - _e326) * 0.25f);
    let _e329 = distanceToSurface;
    let _e330 = strideT;
    let _e332 = (*extinction);
    stepStops = ((_e329 * _e330) * _e332);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e334 = lo_1;
    let _e335 = (*lamp);
    let _e338 = (*lamp)[3u];
    gridLo = max(_e334, (_e335.xyz - vec3(_e338)));
    let _e342 = hi_1;
    let _e343 = (*lamp);
    let _e346 = (*lamp)[3u];
    gridHi = min(_e342, (_e343.xyz + vec3(_e346)));
    let _e350 = gridHi;
    let _e351 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e350 - _e351), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e355 = i;
        if (_e355 < 4i) {
            let _e357 = (*eye);
            let _e358 = (*ray);
            let _e359 = enter;
            let _e360 = i;
            let _e363 = strideT;
            pos = (_e357 + (_e358 * (_e359 + ((f32(_e360) + 0.5f) * _e363))));
            let _e369 = hi_1[2u];
            let _e371 = pos[2u];
            height = max((_e369 - _e371), 0f);
            let _e374 = pos;
            fold = sin(dot(_e374, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e377 = fold;
            let _e378 = pos;
            let _e380 = fold;
            strata = (_e377 * sin((dot(_e378, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e380)));
            let _e384 = height;
            let _e385 = strata;
            layer = max(0f, (_e384 * (1f + (0.32f * _e385))));
            let _e390 = edge;
            let _e391 = layer;
            let _e393 = height;
            let _e399 = strata;
            density = ((smoothstep(0f, _e390, _e391) * (0.78f + (0.42f * min((_e393 / 64f), 1f)))) * (1f + (0.22f * _e399)));
            let _e403 = transmission;
            let _e404 = stepStops;
            let _e406 = density;
            nextT = (_e403 * exp2((-(_e404) * _e406)));
            let _e410 = lightA;
            let _e411 = pos;
            da = (_e410 - _e411);
            let _e413 = lightB;
            let _e414 = pos;
            db = (_e413 - _e414);
            let _e416 = da;
            let _e417 = da;
            fallA = (16384f / (16384f + dot(_e416, _e417)));
            let _e421 = db;
            let _e422 = db;
            fallB = (16384f / (16384f + dot(_e421, _e422)));
            let _e427 = p[3u];
            let _e428 = fallA;
            let _e430 = direction;
            let _e431 = da;
            let _e434 = fallA;
            let _e441 = q[3u];
            let _e442 = fallB;
            let _e444 = direction;
            let _e445 = db;
            let _e448 = fallB;
            direct = (((_e427 * _e428) * (1f + (((0.65f * dot(_e430, _e431)) * sqrt(_e434)) / 128f))) + ((_e441 * _e442) * (1f + (((0.65f * dot(_e444, _e445)) * sqrt(_e448)) / 128f))));
            let _e456 = p[3u];
            let _e458 = q[3u];
            let _e462 = direct;
            source = ((1f - (0.12f * max(_e456, _e458))) + (1.1f * _e462));
            let _e465 = transmission;
            let _e466 = nextT;
            let _e468 = source;
            let _e470 = scatter;
            scatter = (_e470 + ((_e465 - _e466) * _e468));
            let _e472 = (*lamp);
            let _e474 = pos;
            toLamp = (_e472.xyz - _e474);
            let _e476 = toLamp;
            let _e477 = toLamp;
            d2_ = dot(_e476, _e477);
            let _e480 = (*lamp)[3u];
            let _e481 = (_e480 > 0f);
            phi_679_ = _e481;
            if _e481 {
                let _e482 = d2_;
                let _e484 = (*lamp)[3u];
                let _e486 = (*lamp)[3u];
                phi_679_ = (_e482 < (_e484 * _e486));
            }
            let _e490 = phi_679_;
            if _e490 {
                let _e491 = pos;
                let _e492 = gridLo;
                let _e494 = gridScale;
                uv_1 = clamp((((_e491 - _e492) * _e494) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e498 = uv_1;
                cell = min(floor(_e498), vec3<f32>(6f, 6f, 1f));
                let _e501 = uv_1;
                let _e502 = cell;
                w = (_e501 - _e502);
                let _e505 = cell[0u];
                x = i32(_e505);
                let _e507 = x;
                if (_e507 < 4i) {
                    let _e509 = x;
                    let _e512 = (*maskA)[(_e509 & 3i)];
                    local = _e512;
                } else {
                    let _e513 = x;
                    let _e516 = (*maskB)[(_e513 & 3i)];
                    local = _e516;
                }
                let _e517 = local;
                a0_ = _e517;
                let _e518 = x;
                if (_e518 < 3i) {
                    let _e520 = x;
                    let _e524 = (*maskA)[((_e520 + 1i) & 3i)];
                    local_1 = _e524;
                } else {
                    let _e525 = x;
                    let _e529 = (*maskB)[((_e525 + 1i) & 3i)];
                    local_1 = _e529;
                }
                let _e530 = local_1;
                a1_ = _e530;
                let _e531 = a0_;
                let _e532 = a1_;
                let _e533 = a0_;
                let _e534 = a1_;
                let _e537 = cell[1u];
                let _e540 = cell[2u];
                packedBits = ((vec4<f32>(_e531, _e532, _e533, _e534) * exp2((-(_e537) - (8f * _e540)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e546 = packedBits;
                bits = floor(_e546);
                let _e548 = bits;
                shifted = floor((_e548 * 0.5f));
                let _e551 = bits;
                let _e552 = shifted;
                let _e555 = shifted;
                let _e556 = shifted;
                let _e562 = w[1u];
                vis = mix((_e551 - (_e552 * 2f)), (_e555 - (floor((_e556 * 0.5f)) * 2f)), vec4(_e562));
                let _e565 = vis;
                let _e567 = vis;
                let _e570 = w[0u];
                slices = mix(_e565.xz, _e567.yw, vec2(_e570));
                let _e574 = slices[0u];
                let _e576 = slices[1u];
                let _e578 = w[2u];
                visibility = mix(_e574, _e576, _e578);
                let _e580 = d2_;
                let _e582 = (*lamp)[3u];
                let _e584 = (*lamp)[3u];
                radial = (1f - (_e580 / (_e582 * _e584)));
                let _e588 = direction;
                let _e589 = toLamp;
                let _e591 = d2_;
                mu = (dot(_e588, _e589) / sqrt((_e591 + 64f)));
                let _e595 = mu;
                denom = (1.2025f - (0.9f * _e595));
                let _e598 = denom;
                let _e599 = denom;
                phase = (0.7975f / (_e598 * sqrt(_e599)));
                let _e603 = transmission;
                let _e604 = nextT;
                let _e606 = visibility;
                let _e608 = radial;
                let _e610 = radial;
                let _e612 = phase;
                let _e614 = shaft;
                shaft = (_e614 + (((((_e603 - _e604) * _e606) * _e608) * _e610) * _e612));
            }
            let _e616 = nextT;
            transmission = _e616;
            continue;
        } else {
            break;
        }
        continuing {
            let _e617 = i;
            i = (_e617 + 1i);
        }
    }
    let _e619 = transmission;
    let _e620 = scatter;
    let _e621 = shaft;
    return vec3<f32>(_e619, _e620, _e621);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_2: vec3<f32>;
    var param_3: vec3<f32>;
    var param_4: vec4<f32>;
    var param_5: vec4<f32>;
    var param_6: f32;
    var param_7: vec4<f32>;
    var param_8: vec4<f32>;
    var param_9: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var sampledColor1_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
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
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec2<f32>;
    var param_19: f32;
    var fogAmount: f32;
    var param_20: f32;
    var param_21: vec4<f32>;
    var phi_1119_: bool;
    var phi_1194_: bool;

    let _e186 = unnamed.fogEyeT[3u];
    if (_e186 > 0f) {
        let _e188 = fog_tex_coord_1;
        let _e190 = unnamed.fogEyeT;
        let _e194 = unnamed.fogEyeT;
        param_2 = _e194.xyz;
        param_3 = (_e188 - _e190.xyz);
        let _e197 = unnamed.fogDistanceVector;
        param_4 = _e197;
        let _e199 = unnamed.fogDepthVector;
        param_5 = _e199;
        let _e202 = unnamed.fogEyeT[3u];
        param_6 = _e202;
        let _e204 = unnamed.fogLamp;
        param_7 = _e204;
        let _e206 = unnamed.fogMaskA;
        param_8 = _e206;
        let _e208 = unnamed.fogMaskB;
        param_9 = _e208;
        let _e209 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e209;
        let _e211 = transfer[0u];
        opacity = (1f - _e211);
        let _e214 = unnamed.fogColor;
        let _e217 = transfer[1u];
        let _e220 = unnamed.fogRgb;
        let _e223 = transfer[2u];
        let _e226 = opacity;
        let _e229 = (((_e214.xyz * _e217) + (_e220.xyz * _e223)) / vec3(max(_e226, 0.000001f)));
        let _e230 = opacity;
        let _e233 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e229.x, _e229.y, _e229.z, (_e230 * _e233));
    } else {
        let _e242 = unnamed.packed_indices[0i][3u];
        let _e248 = unnamed.packed_indices[0i][3u];
        let _e253 = fog_tex_coord_1;
        let _e255 = textureSample(wired_bindless_images[(_e242 & 4095u)], wired_bindless_samplers[((_e248 >> bitcast<u32>(12i)) & 255u)], _e253.xy);
        let _e257 = unnamed.fogColor;
        fog = (_e255 * _e257);
    }
    param_10 = 0u;
    let _e259 = frag_tex_coord0_1;
    param_11 = _e259;
    param_12 = 0i;
    let _e260 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e260;
    param_13 = 1u;
    let _e261 = frag_tex_coord1_1;
    param_14 = _e261;
    param_15 = 1i;
    let _e262 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e262;
    let _e263 = sampledColor0_;
    color0_ = _e263;
    if override_type_6_ {
        let _e264 = sampledColor1_;
        color1_ = _e264;
        let _e265 = color0_;
        let _e267 = color1_;
        let _e269 = (_e265.xyz + _e267.xyz);
        let _e271 = color0_[3u];
        let _e273 = color1_[3u];
        base = vec4<f32>(_e269.x, _e269.y, _e269.z, (_e271 * _e273));
    } else {
        if override_type_6_1 {
            let _e279 = sampledColor1_;
            color1_1 = _e279;
            let _e280 = color0_;
            let _e282 = color1_1;
            let _e284 = (_e280.xyz + _e282.xyz);
            let _e286 = color0_[3u];
            let _e288 = color1_1[3u];
            base = vec4<f32>(_e284.x, _e284.y, _e284.z, (_e286 * _e288));
        } else {
            let _e294 = sampledColor1_;
            color1_2 = _e294;
            let _e295 = color0_;
            let _e297 = color1_2;
            let _e299 = (_e295.xyz * _e297.xyz);
            base[0u] = _e299.x;
            base[1u] = _e299.y;
            base[2u] = _e299.z;
            let _e307 = color0_[3u];
            let _e309 = color1_2[3u];
            base[3u] = (_e307 * _e309);
        }
    }
    phi_1119_ = override_type_6_2;
    if override_type_6_2 {
        let _e313 = unnamed.worldLightParams;
        phi_1119_ = any((_e313.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e318 = phi_1119_;
    if _e318 {
        let _e321 = unnamed.worldLightParams[1u];
        wetness = clamp(_e321, 0f, 1f);
        let _e325 = unnamed.worldLightParams[2u];
        frost = clamp(_e325, 0f, 1f);
        let _e327 = base;
        luminance = dot(_e327.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e330 = wetness;
        let _e332 = base;
        let _e334 = (_e332.xyz * mix(1f, 0.82f, _e330));
        base[0u] = _e334.x;
        base[1u] = _e334.y;
        base[2u] = _e334.z;
        let _e341 = base;
        let _e343 = luminance;
        let _e345 = luminance;
        let _e347 = luminance;
        let _e349 = frost;
        let _e352 = mix(_e341.xyz, vec3<f32>((_e343 * 0.88f), (_e345 * 0.94f), _e347), vec3((_e349 * 0.55f)));
        base[0u] = _e352.x;
        base[1u] = _e352.y;
        base[2u] = _e352.z;
    }
    let _e361 = unnamed.materialFactors[0u];
    if (_e361 >= 0f) {
        let _e364 = unnamed.materialBaseColor;
        let _e365 = base;
        base = (_e365 * _e364);
    }
    let _e370 = unnamed.packed_indices[2i][3u];
    let _e372 = ((_e370 != 0u) && override_type_6_3);
    phi_1194_ = _e372;
    if _e372 {
        let _e373 = textureDimensions(gtaoMap, 0i);
        phi_1194_ = (vec2<i32>(_e373).x > 8i);
    }
    let _e378 = phi_1194_;
    if _e378 {
        let _e379 = sampledColor0_;
        tint_1 = _e379.xyz;
        if override_type_6_4 {
            let _e381 = sampledColor1_;
            tint_1 = _e381.xyz;
        }
        let _e383 = sampledColor0_;
        baked_1 = _e383.xyz;
        if override_type_6_5 {
            let _e385 = sampledColor1_;
            baked_1 = _e385.xyz;
        }
        let _e387 = gl_FragCoord_1;
        let _e390 = textureLoad(gtaoMap, vec2<i32>(_e387.xy), 0i);
        let _e391 = tint_1;
        param_16 = _e391;
        let _e392 = baked_1;
        param_17 = _e392;
        param_18 = _e390.xy;
        let _e395 = gl_FragCoord_1[3u];
        param_19 = _e395;
        let _e396 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19));
        let _e397 = base;
        let _e399 = (_e397.xyz * _e396);
        base[0u] = _e399.x;
        base[1u] = _e399.y;
        base[2u] = _e399.z;
    }
    let _e406 = color0_;
    let _e409 = unnamed.emissionRadiance;
    let _e412 = base;
    let _e414 = (_e412.xyz + (_e406.xyz * _e409.xyz));
    base[0u] = _e414.x;
    base[1u] = _e414.y;
    base[2u] = _e414.z;
    let _e421 = wired_advanced_fog_enabled_u0028_();
    if _e421 {
        let _e422 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e422;
        if override_type_6_6 {
            let _e423 = fogAmount;
            let _e425 = base;
            let _e427 = (_e425.xyz * (1f - _e423));
            base[0u] = _e427.x;
            base[1u] = _e427.y;
            base[2u] = _e427.z;
        } else {
            if override_type_6_7 {
                let _e434 = fogAmount;
                let _e436 = base;
                base = (_e436 * (1f - _e434));
            } else {
                if override_type_6_8 {
                    let _e438 = fogAmount;
                    let _e441 = base[3u];
                    base[3u] = (_e441 * (1f - _e438));
                } else {
                    let _e444 = base;
                    let _e447 = unnamed.advancedFogColorDensity;
                    let _e449 = fogAmount;
                    let _e451 = mix(_e444.xyz, _e447.xyz, vec3(_e449));
                    base[0u] = _e451.x;
                    base[1u] = _e451.y;
                    base[2u] = _e451.z;
                }
            }
        }
    } else {
        if override_type_6_9 {
            let _e458 = base;
            let _e461 = fog[3u];
            let _e463 = (_e458.xyz * (1f - _e461));
            base[0u] = _e463.x;
            base[1u] = _e463.y;
            base[2u] = _e463.z;
        } else {
            if override_type_6_10 {
                let _e470 = base;
                let _e472 = fog[3u];
                base = (_e470 * (1f - _e472));
            } else {
                if override_type_6_11 {
                    let _e476 = base[3u];
                    let _e478 = fog[3u];
                    base[3u] = (_e476 * (1f - _e478));
                } else {
                    let _e482 = base;
                    let _e483 = fog;
                    let _e485 = fog[3u];
                    base = mix(_e482, _e483, vec4(_e485));
                }
            }
        }
    }
    if override_type_6_12 {
        let _e489 = base[3u];
        if (_e489 == 0f) {
            discard;
        }
    } else {
        if override_type_6_13 {
            let _e491 = base;
            let _e493 = base;
            if (dot(_e491.xyz, _e493.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e497 = base;
    out_color = _e497;
    param_20 = 1f;
    let _e498 = base;
    param_21 = _e498;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
