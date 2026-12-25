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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_: bool = (lightmap_slot == 1i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_1: bool = (tex_mode == 1i);
override override_type_3_2: bool = (tex_mode == 2i);
override override_type_3_3: bool = (override_type_3_1 || override_type_3_2);
override override_type_3_4: bool = (tex_mode == 3i);
override override_type_3_5: bool = (tex_mode == 4i);
override override_type_3_6: bool = (tex_mode == 5i);
override override_type_3_7: bool = (tex_mode == 6i);
override override_type_3_8: bool = (tex_mode == 7i);
override override_type_3_9: bool = (lightmap_slot != 0i);
override override_type_3_10: bool = (lightmap_slot != 0i);
override override_type_3_11: bool = (lightmap_slot == 1i);
override override_type_3_12: bool = (lightmap_slot == 2i);
override override_type_3_13: bool = (lightmap_slot == 3i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_14: bool = (ibl_enabled != 0i);
override override_type_3_15: bool = (ibl_enabled == 1i);
@id(10) override acff: i32 = 0i;
override override_type_3_16: bool = (acff == 1i);
override override_type_3_17: bool = (acff == 2i);
override override_type_3_18: bool = (acff == 3i);
override override_type_3_19: bool = (acff == 1i);
override override_type_3_20: bool = (acff == 2i);
override override_type_3_21: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_22: bool = (discard_mode == 1i);
override override_type_3_23: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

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
var<private> ibl_N_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> ibl_V_1: vec3<f32>;
@group(2) @binding(6)
var previousRadianceCube: texture_cube<f32>;
@group(2) @binding(38)
var previousRadianceCube_sampler: sampler;
@group(2) @binding(3)
var radianceCube: texture_cube<f32>;
@group(2) @binding(35)
var radianceCube_sampler: sampler;
@group(2) @binding(1)
var brdfLut: texture_2d<f32>;
@group(2) @binding(33)
var brdfLut_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e173 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e173 + 0.5f));
    let _e178 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e180 = fogType;
    let _e183 = fogType;
    return (((_e178 > 0.5f) && (_e180 >= 1i)) && (_e183 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e173 = wired_advanced_fog_enabled_u0028_();
    if !(_e173) {
        return 0f;
    }
    let _e176 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e176, 0.000001f));
    let _e181 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e181 + 0.5f));
    let _e184 = fogType_1;
    if (_e184 == 1i) {
        let _e188 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e188 <= 0f) {
            return 0f;
        }
        let _e190 = viewDepth;
        let _e193 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e190 / _e193), 0f, 1f);
    }
    let _e198 = unnamed.advancedFogColorDensity[3u];
    let _e200 = viewDepth;
    opticalDepth = (max(_e198, 0f) * _e200);
    let _e202 = fogType_1;
    if (_e202 == 2i) {
        let _e204 = opticalDepth;
        return clamp((1f - exp(-(_e204))), 0f, 1f);
    }
    let _e209 = opticalDepth;
    let _e210 = opticalDepth;
    return clamp((1f - exp(-((_e209 * _e210)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e176 = (*cosTheta);
    t = (1f - _e176);
    let _e178 = t;
    let _e179 = t;
    t2_ = (_e178 * _e179);
    let _e181 = (*roughness);
    let _e184 = (*F0_);
    Fmax = max(vec3((1f - _e181)), _e184);
    let _e186 = (*F0_);
    let _e187 = Fmax;
    let _e188 = (*F0_);
    let _e190 = t2_;
    let _e191 = t2_;
    let _e193 = t;
    return (_e186 + ((_e187 - _e188) * ((_e190 * _e191) * _e193)));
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

    let _e183 = (*hist)[1u];
    let _e184 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e183 * _e184) - 1f))));
    let _e191 = (*hist)[0u];
    raw = clamp(_e191, 0f, 1f);
    let _e193 = raw;
    let _e194 = raw;
    let _e198 = confidence;
    v = mix(1f, (_e193 * (0.35f + (0.65f * _e194))), _e198);
    let _e200 = (*tint);
    c = clamp(_e200, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e202 = c;
    let _e205 = v;
    let _e207 = c;
    let _e211 = v;
    let _e213 = c;
    let _e217 = v;
    bounce = (((((((((_e202 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e205) - (_e207 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e211) + (_e213 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e217);
    let _e219 = (*baked);
    light = dot(_e219, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e221 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e221)));
    let _e225 = weight;
    let _e227 = v;
    let _e229 = v;
    gain = (1f - (((0.72f * _e225) * _e227) * (1f - _e229)));
    let _e233 = gain;
    let _e234 = bounce;
    let _e235 = v;
    let _e238 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e234, vec3(_e235), vec3<f32>(1f, 1f, 1f)), vec3(_e238)) * _e233);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e173 = (*rgb);
    let _e176 = unnamed.worldLightParams[0u];
    boosted = (_e173 * _e176);
    let _e179 = boosted[0u];
    let _e181 = boosted[1u];
    let _e183 = boosted[2u];
    peak = max(_e179, max(_e181, _e183));
    let _e186 = peak;
    if (_e186 > 1f) {
        let _e188 = peak;
        let _e189 = boosted;
        boosted = (_e189 / vec3(_e188));
    }
    let _e192 = boosted;
    return _e192;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e174 = (*c_1);
    (*c_1) = max(_e174, vec3<f32>(0f, 0f, 0f));
    let _e176 = (*c_1);
    cutoff = (_e176 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e178 = (*c_1);
    lo = (_e178 / vec3(12.92f));
    let _e181 = (*c_1);
    hi = pow(((_e181 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e186 = hi;
    let _e187 = lo;
    let _e188 = cutoff;
    return mix(_e186, _e187, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e188));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e176 = (*role);
    let _e178 = (*role);
    let _e183 = unnamed.packed_indices[(_e176 / 4u)][(_e178 % 4u)];
    let _e186 = (*role);
    let _e188 = (*role);
    let _e193 = unnamed.packed_indices[(_e186 / 4u)][(_e188 % 4u)];
    let _e198 = (*uv);
    let _e199 = textureSample(wired_bindless_images[(_e183 & 4095u)], wired_bindless_samplers[((_e193 >> bitcast<u32>(12i)) & 255u)], _e198);
    c_2 = _e199;
    let _e200 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e200))) == 0i) {
        let _e205 = c_2;
        param = _e205.xyz;
        let _e207 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e207.x;
        c_2[1u] = _e207.y;
        c_2[2u] = _e207.z;
    }
    let _e214 = (*slot);
    if (lightmap_slot == (_e214 + 1i)) {
        let _e217 = c_2;
        param_1 = _e217.xyz;
        let _e219 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e219.x;
        c_2[1u] = _e219.y;
        c_2[2u] = _e219.z;
    }
    let _e226 = c_2;
    return _e226;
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
    var phi_687_: bool;

    let _e238 = (*lower);
    lo_1 = _e238.xyz;
    let _e240 = (*upper);
    hi_1 = _e240.xyz;
    let _e242 = (*ray);
    let _e245 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e242)) / max(abs(_e245), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e249 = lo_1;
    let _e250 = (*eye);
    let _e252 = inv;
    a = ((_e249 - _e250) * _e252);
    let _e254 = hi_1;
    let _e255 = (*eye);
    let _e257 = inv;
    b = ((_e254 - _e255) * _e257);
    let _e259 = a;
    let _e260 = b;
    nearT = min(_e259, _e260);
    let _e262 = a;
    let _e263 = b;
    farT = max(_e262, _e263);
    let _e266 = nearT[0u];
    let _e268 = nearT[1u];
    let _e270 = nearT[2u];
    enter = max(0f, max(_e266, max(_e268, _e270)));
    let _e275 = farT[0u];
    let _e277 = farT[1u];
    let _e279 = farT[2u];
    leave = min(1f, min(_e275, min(_e277, _e279)));
    let _e283 = leave;
    let _e284 = enter;
    if (_e283 <= _e284) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e287 = (*lower)[3u];
    let _e289 = scale;
    p = floor((vec4(_e287) / _e289));
    let _e293 = (*upper)[3u];
    let _e295 = scale;
    q = floor((vec4(_e293) / _e295));
    let _e298 = p;
    let _e299 = p;
    p = ((_e298 - (floor((_e299 / vec4(64f))) * 64f)) / vec4(63f));
    let _e307 = q;
    let _e308 = q;
    q = ((_e307 - (floor((_e308 / vec4(64f))) * 64f)) / vec4(63f));
    let _e316 = hi_1;
    let _e317 = lo_1;
    extent = ((_e316 - _e317) + vec3<f32>(0f, 0f, 128f));
    let _e320 = lo_1;
    let _e321 = p;
    let _e323 = extent;
    lightA = (_e320 + (_e321.xyz * _e323));
    let _e326 = lo_1;
    let _e327 = q;
    let _e329 = extent;
    lightB = (_e326 + (_e327.xyz * _e329));
    let _e333 = hi_1[2u];
    let _e335 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e333 - _e335) * 0.4f)));
    let _e340 = (*ray);
    distanceToSurface = max(length(_e340), 0.0001f);
    let _e343 = (*ray);
    let _e344 = distanceToSurface;
    direction = (_e343 / vec3(_e344));
    let _e347 = leave;
    let _e348 = enter;
    strideT = ((_e347 - _e348) * 0.25f);
    let _e351 = distanceToSurface;
    let _e352 = strideT;
    let _e354 = (*extinction);
    stepStops = ((_e351 * _e352) * _e354);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e356 = lo_1;
    let _e357 = (*lamp);
    let _e360 = (*lamp)[3u];
    gridLo = max(_e356, (_e357.xyz - vec3(_e360)));
    let _e364 = hi_1;
    let _e365 = (*lamp);
    let _e368 = (*lamp)[3u];
    gridHi = min(_e364, (_e365.xyz + vec3(_e368)));
    let _e372 = gridHi;
    let _e373 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e372 - _e373), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e377 = i;
        if (_e377 < 4i) {
            let _e379 = (*eye);
            let _e380 = (*ray);
            let _e381 = enter;
            let _e382 = i;
            let _e385 = strideT;
            pos = (_e379 + (_e380 * (_e381 + ((f32(_e382) + 0.5f) * _e385))));
            let _e391 = hi_1[2u];
            let _e393 = pos[2u];
            height = max((_e391 - _e393), 0f);
            let _e396 = pos;
            fold = sin(dot(_e396, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e399 = fold;
            let _e400 = pos;
            let _e402 = fold;
            strata = (_e399 * sin((dot(_e400, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e402)));
            let _e406 = height;
            let _e407 = strata;
            layer = max(0f, (_e406 * (1f + (0.32f * _e407))));
            let _e412 = edge;
            let _e413 = layer;
            let _e415 = height;
            let _e421 = strata;
            density = ((smoothstep(0f, _e412, _e413) * (0.78f + (0.42f * min((_e415 / 64f), 1f)))) * (1f + (0.22f * _e421)));
            let _e425 = transmission;
            let _e426 = stepStops;
            let _e428 = density;
            nextT = (_e425 * exp2((-(_e426) * _e428)));
            let _e432 = lightA;
            let _e433 = pos;
            da = (_e432 - _e433);
            let _e435 = lightB;
            let _e436 = pos;
            db = (_e435 - _e436);
            let _e438 = da;
            let _e439 = da;
            fallA = (16384f / (16384f + dot(_e438, _e439)));
            let _e443 = db;
            let _e444 = db;
            fallB = (16384f / (16384f + dot(_e443, _e444)));
            let _e449 = p[3u];
            let _e450 = fallA;
            let _e452 = direction;
            let _e453 = da;
            let _e456 = fallA;
            let _e463 = q[3u];
            let _e464 = fallB;
            let _e466 = direction;
            let _e467 = db;
            let _e470 = fallB;
            direct = (((_e449 * _e450) * (1f + (((0.65f * dot(_e452, _e453)) * sqrt(_e456)) / 128f))) + ((_e463 * _e464) * (1f + (((0.65f * dot(_e466, _e467)) * sqrt(_e470)) / 128f))));
            let _e478 = p[3u];
            let _e480 = q[3u];
            let _e484 = direct;
            source = ((1f - (0.12f * max(_e478, _e480))) + (1.1f * _e484));
            let _e487 = transmission;
            let _e488 = nextT;
            let _e490 = source;
            let _e492 = scatter;
            scatter = (_e492 + ((_e487 - _e488) * _e490));
            let _e494 = (*lamp);
            let _e496 = pos;
            toLamp = (_e494.xyz - _e496);
            let _e498 = toLamp;
            let _e499 = toLamp;
            d2_ = dot(_e498, _e499);
            let _e502 = (*lamp)[3u];
            let _e503 = (_e502 > 0f);
            phi_687_ = _e503;
            if _e503 {
                let _e504 = d2_;
                let _e506 = (*lamp)[3u];
                let _e508 = (*lamp)[3u];
                phi_687_ = (_e504 < (_e506 * _e508));
            }
            let _e512 = phi_687_;
            if _e512 {
                let _e513 = pos;
                let _e514 = gridLo;
                let _e516 = gridScale;
                uv_1 = clamp((((_e513 - _e514) * _e516) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e520 = uv_1;
                cell = min(floor(_e520), vec3<f32>(6f, 6f, 1f));
                let _e523 = uv_1;
                let _e524 = cell;
                w = (_e523 - _e524);
                let _e527 = cell[0u];
                x = i32(_e527);
                let _e529 = x;
                if (_e529 < 4i) {
                    let _e531 = x;
                    let _e534 = (*maskA)[(_e531 & 3i)];
                    local = _e534;
                } else {
                    let _e535 = x;
                    let _e538 = (*maskB)[(_e535 & 3i)];
                    local = _e538;
                }
                let _e539 = local;
                a0_ = _e539;
                let _e540 = x;
                if (_e540 < 3i) {
                    let _e542 = x;
                    let _e546 = (*maskA)[((_e542 + 1i) & 3i)];
                    local_1 = _e546;
                } else {
                    let _e547 = x;
                    let _e551 = (*maskB)[((_e547 + 1i) & 3i)];
                    local_1 = _e551;
                }
                let _e552 = local_1;
                a1_ = _e552;
                let _e553 = a0_;
                let _e554 = a1_;
                let _e555 = a0_;
                let _e556 = a1_;
                let _e559 = cell[1u];
                let _e562 = cell[2u];
                packedBits = ((vec4<f32>(_e553, _e554, _e555, _e556) * exp2((-(_e559) - (8f * _e562)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e568 = packedBits;
                bits = floor(_e568);
                let _e570 = bits;
                shifted = floor((_e570 * 0.5f));
                let _e573 = bits;
                let _e574 = shifted;
                let _e577 = shifted;
                let _e578 = shifted;
                let _e584 = w[1u];
                vis = mix((_e573 - (_e574 * 2f)), (_e577 - (floor((_e578 * 0.5f)) * 2f)), vec4(_e584));
                let _e587 = vis;
                let _e589 = vis;
                let _e592 = w[0u];
                slices = mix(_e587.xz, _e589.yw, vec2(_e592));
                let _e596 = slices[0u];
                let _e598 = slices[1u];
                let _e600 = w[2u];
                visibility = mix(_e596, _e598, _e600);
                let _e602 = d2_;
                let _e604 = (*lamp)[3u];
                let _e606 = (*lamp)[3u];
                radial = (1f - (_e602 / (_e604 * _e606)));
                let _e610 = direction;
                let _e611 = toLamp;
                let _e613 = d2_;
                mu = (dot(_e610, _e611) / sqrt((_e613 + 64f)));
                let _e617 = mu;
                denom = (1.2025f - (0.9f * _e617));
                let _e620 = denom;
                let _e621 = denom;
                phase = (0.7975f / (_e620 * sqrt(_e621)));
                let _e625 = transmission;
                let _e626 = nextT;
                let _e628 = visibility;
                let _e630 = radial;
                let _e632 = radial;
                let _e634 = phase;
                let _e636 = shaft;
                shaft = (_e636 + (((((_e625 - _e626) * _e628) * _e630) * _e632) * _e634));
            }
            let _e638 = nextT;
            transmission = _e638;
            continue;
        } else {
            break;
        }
        continuing {
            let _e639 = i;
            i = (_e639 + 1i);
        }
    }
    let _e641 = transmission;
    let _e642 = scatter;
    let _e643 = shaft;
    return vec3<f32>(_e641, _e642, _e643);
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
    var frag_color0_: vec4<f32>;
    var param_10: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_11: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_12: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var sampledColor1_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor2_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var materialAlbedo: vec3<f32>;
    var local_2: vec3<f32>;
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
    var upward: f32;
    var snowCoverage: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_22: vec3<f32>;
    var param_23: vec3<f32>;
    var param_24: vec2<f32>;
    var param_25: f32;
    var orm: vec3<f32>;
    var local_3: vec3<f32>;
    var ao: f32;
    var roughness_1: f32;
    var metalness: f32;
    var ibl_n: vec3<f32>;
    var ibl_v: vec3<f32>;
    var F0_1: vec3<f32>;
    var NdotV: f32;
    var F_amb: vec3<f32>;
    var param_26: f32;
    var param_27: vec3<f32>;
    var param_28: f32;
    var R: vec3<f32>;
    var environmentBlend: f32;
    var previousPrefiltered: vec3<f32>;
    var prefiltered: vec3<f32>;
    var currentPrefiltered: vec3<f32>;
    var local_4: vec3<f32>;
    var envBRDF: vec2<f32>;
    var specularIBL: vec3<f32>;
    var gtaoUV: vec2<f32>;
    var gtao_vis: f32;
    var local_5: f32;
    var fogAmount: f32;
    var phi_1351_: bool;
    var phi_1453_: bool;

    let _e255 = unnamed.fogEyeT[3u];
    if (_e255 > 0f) {
        let _e257 = fog_tex_coord_1;
        let _e259 = unnamed.fogEyeT;
        let _e263 = unnamed.fogEyeT;
        param_2 = _e263.xyz;
        param_3 = (_e257 - _e259.xyz);
        let _e266 = unnamed.fogDistanceVector;
        param_4 = _e266;
        let _e268 = unnamed.fogDepthVector;
        param_5 = _e268;
        let _e271 = unnamed.fogEyeT[3u];
        param_6 = _e271;
        let _e273 = unnamed.fogLamp;
        param_7 = _e273;
        let _e275 = unnamed.fogMaskA;
        param_8 = _e275;
        let _e277 = unnamed.fogMaskB;
        param_9 = _e277;
        let _e278 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e278;
        let _e280 = transfer[0u];
        opacity = (1f - _e280);
        let _e283 = unnamed.fogColor;
        let _e286 = transfer[1u];
        let _e289 = unnamed.fogRgb;
        let _e292 = transfer[2u];
        let _e295 = opacity;
        let _e298 = (((_e283.xyz * _e286) + (_e289.xyz * _e292)) / vec3(max(_e295, 0.000001f)));
        let _e299 = opacity;
        let _e302 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e298.x, _e298.y, _e298.z, (_e299 * _e302));
    } else {
        let _e311 = unnamed.packed_indices[0i][3u];
        let _e317 = unnamed.packed_indices[0i][3u];
        let _e322 = fog_tex_coord_1;
        let _e324 = textureSample(wired_bindless_images[(_e311 & 4095u)], wired_bindless_samplers[((_e317 >> bitcast<u32>(12i)) & 255u)], _e322.xy);
        let _e326 = unnamed.fogColor;
        fog = (_e324 * _e326);
    }
    let _e328 = frag_color0In_1;
    param_10 = _e328.xyz;
    let _e330 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e332 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e330.x, _e330.y, _e330.z, _e332);
    let _e337 = frag_color1In_1;
    param_11 = _e337.xyz;
    let _e339 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e341 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e339.x, _e339.y, _e339.z, _e341);
    let _e346 = frag_color2In_1;
    param_12 = _e346.xyz;
    let _e348 = sRGBToLinear_u0028_vf3_u003b((&param_12));
    let _e350 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e348.x, _e348.y, _e348.z, _e350);
    param_13 = 0u;
    let _e355 = frag_tex_coord0_1;
    param_14 = _e355;
    param_15 = 0i;
    let _e356 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e356;
    param_16 = 1u;
    let _e357 = frag_tex_coord1_1;
    param_17 = _e357;
    param_18 = 1i;
    let _e358 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e358;
    param_19 = 2u;
    let _e359 = frag_tex_coord2_1;
    param_20 = _e359;
    param_21 = 2i;
    let _e360 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor2_ = _e360;
    if override_type_3_ {
        let _e361 = sampledColor1_;
        local_2 = _e361.xyz;
    } else {
        let _e363 = sampledColor0_;
        local_2 = _e363.xyz;
    }
    let _e365 = local_2;
    materialAlbedo = _e365;
    let _e366 = sampledColor0_;
    let _e367 = frag_color0_;
    color0_ = (_e366 * _e367);
    if override_type_3_3 {
        let _e369 = sampledColor1_;
        let _e370 = frag_color1_;
        color1_ = (_e369 * _e370);
        let _e372 = sampledColor2_;
        let _e373 = frag_color2_;
        color2_ = (_e372 * _e373);
        let _e375 = color0_;
        let _e377 = color1_;
        let _e380 = color2_;
        let _e382 = ((_e375.xyz + _e377.xyz) + _e380.xyz);
        let _e384 = color0_[3u];
        let _e386 = color1_[3u];
        let _e389 = color2_[3u];
        base = vec4<f32>(_e382.x, _e382.y, _e382.z, ((_e384 * _e386) * _e389));
    } else {
        if override_type_3_4 {
            let _e395 = sampledColor1_;
            let _e396 = frag_color1_;
            color1_1 = (_e395 * _e396);
            let _e398 = sampledColor2_;
            let _e399 = frag_color2_;
            color2_1 = (_e398 * _e399);
            let _e402 = color0_[3u];
            let _e403 = color0_;
            color0_ = (_e403 * _e402);
            let _e406 = color1_1[3u];
            let _e407 = color1_1;
            color1_1 = (_e407 * _e406);
            let _e410 = color2_1[3u];
            let _e411 = color2_1;
            color2_1 = (_e411 * _e410);
            let _e413 = color0_;
            let _e415 = color1_1;
            let _e418 = color2_1;
            let _e420 = ((_e413.xyz + _e415.xyz) + _e418.xyz);
            let _e422 = color0_[3u];
            let _e424 = color1_1[3u];
            let _e427 = color2_1[3u];
            base = vec4<f32>(_e420.x, _e420.y, _e420.z, ((_e422 * _e424) * _e427));
        } else {
            if override_type_3_5 {
                let _e433 = sampledColor1_;
                let _e434 = frag_color1_;
                color1_2 = (_e433 * _e434);
                let _e436 = sampledColor2_;
                let _e437 = frag_color2_;
                color2_2 = (_e436 * _e437);
                let _e440 = color0_[3u];
                let _e442 = color0_;
                color0_ = (_e442 * (1f - _e440));
                let _e445 = color1_2[3u];
                let _e447 = color1_2;
                color1_2 = (_e447 * (1f - _e445));
                let _e450 = color2_2[3u];
                let _e452 = color2_2;
                color2_2 = (_e452 * (1f - _e450));
                let _e454 = color0_;
                let _e456 = color1_2;
                let _e459 = color2_2;
                let _e461 = ((_e454.xyz + _e456.xyz) + _e459.xyz);
                let _e463 = color0_[3u];
                let _e465 = color1_2[3u];
                let _e468 = color2_2[3u];
                base = vec4<f32>(_e461.x, _e461.y, _e461.z, ((_e463 * _e465) * _e468));
            } else {
                if override_type_3_6 {
                    let _e474 = sampledColor1_;
                    let _e475 = frag_color1_;
                    color1_3 = (_e474 * _e475);
                    let _e477 = sampledColor2_;
                    let _e478 = frag_color2_;
                    color2_3 = (_e477 * _e478);
                    let _e480 = color0_;
                    let _e481 = color1_3;
                    let _e483 = color1_3[3u];
                    let _e486 = color2_3;
                    let _e488 = color2_3[3u];
                    base = mix(mix(_e480, _e481, vec4(_e483)), _e486, vec4(_e488));
                } else {
                    if override_type_3_7 {
                        let _e491 = sampledColor1_;
                        let _e492 = frag_color1_;
                        color1_4 = (_e491 * _e492);
                        let _e494 = sampledColor2_;
                        let _e495 = frag_color2_;
                        color2_4 = (_e494 * _e495);
                        let _e497 = color2_4;
                        let _e498 = color1_4;
                        let _e499 = color0_;
                        let _e501 = color1_4[3u];
                        let _e505 = color2_4[3u];
                        base = mix(_e497, mix(_e498, _e499, vec4(_e501)), vec4(_e505));
                    } else {
                        if override_type_3_8 {
                            let _e508 = sampledColor1_;
                            let _e509 = frag_color1_;
                            color1_5 = (_e508 * _e509);
                            let _e511 = sampledColor2_;
                            let _e512 = frag_color2_;
                            color2_5 = (_e511 * _e512);
                            let _e514 = color2_5;
                            let _e516 = color2_5[3u];
                            let _e519 = color1_5;
                            let _e521 = color1_5[3u];
                            let _e525 = color0_;
                            base = (((_e514 + vec4(_e516)) * (_e519 + vec4(_e521))) * _e525);
                        } else {
                            let _e527 = sampledColor1_;
                            let _e528 = frag_color1_;
                            color1_6 = (_e527 * _e528);
                            let _e530 = sampledColor2_;
                            let _e531 = frag_color2_;
                            color2_6 = (_e530 * _e531);
                            let _e533 = color0_;
                            let _e535 = color1_6;
                            let _e538 = color2_6;
                            let _e540 = ((_e533.xyz * _e535.xyz) * _e538.xyz);
                            base[0u] = _e540.x;
                            base[1u] = _e540.y;
                            base[2u] = _e540.z;
                            let _e548 = color0_[3u];
                            let _e550 = color1_6[3u];
                            let _e553 = color2_6[3u];
                            base[3u] = ((_e548 * _e550) * _e553);
                        }
                    }
                }
            }
        }
    }
    phi_1351_ = override_type_3_9;
    if override_type_3_9 {
        let _e557 = unnamed.worldLightParams;
        phi_1351_ = any((_e557.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e562 = phi_1351_;
    if _e562 {
        let _e565 = unnamed.worldLightParams[1u];
        wetness = clamp(_e565, 0f, 1f);
        let _e569 = unnamed.worldLightParams[2u];
        frost = clamp(_e569, 0f, 1f);
        let _e571 = base;
        luminance = dot(_e571.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e574 = wetness;
        let _e576 = base;
        let _e578 = (_e576.xyz * mix(1f, 0.82f, _e574));
        base[0u] = _e578.x;
        base[1u] = _e578.y;
        base[2u] = _e578.z;
        let _e585 = base;
        let _e587 = luminance;
        let _e589 = luminance;
        let _e591 = luminance;
        let _e593 = frost;
        let _e596 = mix(_e585.xyz, vec3<f32>((_e587 * 0.88f), (_e589 * 0.94f), _e591), vec3((_e593 * 0.55f)));
        base[0u] = _e596.x;
        base[1u] = _e596.y;
        base[2u] = _e596.z;
        let _e603 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e603).z);
        let _e609 = unnamed.worldLightParams[3u];
        let _e611 = upward;
        snowCoverage = (clamp(_e609, 0f, 1f) * _e611);
        let _e613 = base;
        let _e615 = snowCoverage;
        let _e618 = mix(_e613.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e615 * 0.82f)));
        base[0u] = _e618.x;
        base[1u] = _e618.y;
        base[2u] = _e618.z;
    }
    let _e627 = unnamed.materialFactors[0u];
    if (_e627 >= 0f) {
        let _e630 = unnamed.materialBaseColor;
        let _e631 = base;
        base = (_e631 * _e630);
    }
    let _e636 = unnamed.packed_indices[2i][3u];
    let _e638 = ((_e636 != 0u) && override_type_3_10);
    phi_1453_ = _e638;
    if _e638 {
        let _e639 = textureDimensions(gtaoMap, 0i);
        phi_1453_ = (vec2<i32>(_e639).x > 8i);
    }
    let _e644 = phi_1453_;
    if _e644 {
        let _e645 = sampledColor0_;
        tint_1 = _e645.xyz;
        if override_type_3_11 {
            let _e647 = sampledColor1_;
            tint_1 = _e647.xyz;
        }
        let _e649 = sampledColor0_;
        baked_1 = _e649.xyz;
        if override_type_3_12 {
            let _e651 = sampledColor1_;
            baked_1 = _e651.xyz;
        }
        if override_type_3_13 {
            let _e653 = sampledColor2_;
            baked_1 = _e653.xyz;
        }
        let _e655 = gl_FragCoord_1;
        let _e658 = textureLoad(gtaoMap, vec2<i32>(_e655.xy), 0i);
        let _e659 = tint_1;
        param_22 = _e659;
        let _e660 = baked_1;
        param_23 = _e660;
        param_24 = _e658.xy;
        let _e663 = gl_FragCoord_1[3u];
        param_25 = _e663;
        let _e664 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_22), (&param_23), (&param_24), (&param_25));
        let _e665 = base;
        let _e667 = (_e665.xyz * _e664);
        base[0u] = _e667.x;
        base[1u] = _e667.y;
        base[2u] = _e667.z;
    }
    let _e674 = color0_;
    let _e677 = unnamed.emissionRadiance;
    let _e680 = base;
    let _e682 = (_e680.xyz + (_e674.xyz * _e677.xyz));
    base[0u] = _e682.x;
    base[1u] = _e682.y;
    base[2u] = _e682.z;
    if override_type_3_14 {
        if override_type_3_15 {
            let _e692 = unnamed.packed_indices[2i][0u];
            let _e698 = unnamed.packed_indices[2i][0u];
            let _e703 = frag_tex_coord0_1;
            let _e704 = textureSample(wired_bindless_images[(_e692 & 4095u)], wired_bindless_samplers[((_e698 >> bitcast<u32>(12i)) & 255u)], _e703);
            local_3 = _e704.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e706 = local_3;
        orm = _e706;
        let _e708 = orm[0u];
        let _e711 = unnamed.materialFactors[2u];
        ao = mix(1f, _e708, clamp(_e711, 0f, 1f));
        let _e715 = orm[1u];
        let _e718 = unnamed.materialFactors[1u];
        let _e722 = unnamed.worldLightParams[1u];
        let _e727 = unnamed.worldLightParams[2u];
        let _e732 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e715 * _e718) - (0.35f * _e722)) + (0.3f * _e727)) + (0.4f * _e732)), 0.04f, 1f);
        let _e737 = orm[2u];
        let _e740 = unnamed.materialFactors[0u];
        metalness = clamp((_e737 * _e740), 0f, 1f);
        let _e743 = ibl_N_1;
        ibl_n = normalize(_e743);
        let _e745 = ibl_V_1;
        ibl_v = normalize(_e745);
        let _e747 = materialAlbedo;
        let _e749 = unnamed.materialBaseColor;
        let _e752 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e747 * _e749.xyz), vec3(_e752));
        let _e755 = ibl_n;
        let _e756 = ibl_v;
        NdotV = max(dot(_e755, _e756), 0f);
        let _e759 = NdotV;
        param_26 = _e759;
        let _e760 = F0_1;
        param_27 = _e760;
        let _e761 = roughness_1;
        param_28 = _e761;
        let _e762 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_26), (&param_27), (&param_28));
        F_amb = _e762;
        let _e763 = ibl_v;
        let _e765 = ibl_n;
        R = reflect(-(_e763), _e765);
        let _e769 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e769, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e771 = environmentBlend;
        if (_e771 < 1f) {
            let _e773 = R;
            let _e774 = roughness_1;
            let _e775 = textureNumLevels(previousRadianceCube);
            let _e780 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e773, (_e774 * f32((i32(_e775) - 1i))));
            previousPrefiltered = _e780.xyz;
        }
        let _e782 = previousPrefiltered;
        prefiltered = _e782;
        let _e783 = environmentBlend;
        if (_e783 > 0f) {
            let _e785 = R;
            let _e786 = roughness_1;
            let _e787 = textureNumLevels(radianceCube);
            let _e792 = textureSampleLevel(radianceCube, radianceCube_sampler, _e785, (_e786 * f32((i32(_e787) - 1i))));
            currentPrefiltered = _e792.xyz;
            let _e794 = environmentBlend;
            if (_e794 == 1f) {
                let _e796 = currentPrefiltered;
                local_4 = _e796;
            } else {
                let _e797 = previousPrefiltered;
                let _e798 = currentPrefiltered;
                let _e799 = environmentBlend;
                local_4 = mix(_e797, _e798, vec3(_e799));
            }
            let _e802 = local_4;
            prefiltered = _e802;
        }
        let _e803 = NdotV;
        let _e804 = roughness_1;
        let _e806 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e803, _e804), 0f);
        envBRDF = _e806.xy;
        let _e808 = prefiltered;
        let _e809 = F_amb;
        let _e811 = envBRDF[0u];
        let _e814 = envBRDF[1u];
        let _e818 = ao;
        specularIBL = ((_e808 * ((_e809 * _e811) + vec3(_e814))) * _e818);
        let _e820 = gl_FragCoord_1;
        let _e822 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e820.xy / vec2<f32>(vec2<i32>(_e822)));
        let _e829 = unnamed.packed_indices[2i][3u];
        if (_e829 != 0u) {
            let _e831 = gtaoUV;
            let _e832 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e831, 0f);
            local_5 = _e832.x;
        } else {
            local_5 = 1f;
        }
        let _e834 = local_5;
        gtao_vis = _e834;
        let _e835 = gtao_vis;
        let _e836 = specularIBL;
        specularIBL = (_e836 * _e835);
        let _e838 = specularIBL;
        let _e839 = base;
        let _e841 = (_e839.xyz + _e838);
        base[0u] = _e841.x;
        base[1u] = _e841.y;
        base[2u] = _e841.z;
    }
    let _e848 = wired_advanced_fog_enabled_u0028_();
    if _e848 {
        let _e849 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e849;
        if override_type_3_16 {
            let _e850 = fogAmount;
            let _e852 = base;
            let _e854 = (_e852.xyz * (1f - _e850));
            base[0u] = _e854.x;
            base[1u] = _e854.y;
            base[2u] = _e854.z;
        } else {
            if override_type_3_17 {
                let _e861 = fogAmount;
                let _e863 = base;
                base = (_e863 * (1f - _e861));
            } else {
                if override_type_3_18 {
                    let _e865 = fogAmount;
                    let _e868 = base[3u];
                    base[3u] = (_e868 * (1f - _e865));
                } else {
                    let _e871 = base;
                    let _e874 = unnamed.advancedFogColorDensity;
                    let _e876 = fogAmount;
                    let _e878 = mix(_e871.xyz, _e874.xyz, vec3(_e876));
                    base[0u] = _e878.x;
                    base[1u] = _e878.y;
                    base[2u] = _e878.z;
                }
            }
        }
    } else {
        if override_type_3_19 {
            let _e885 = base;
            let _e888 = fog[3u];
            let _e890 = (_e885.xyz * (1f - _e888));
            base[0u] = _e890.x;
            base[1u] = _e890.y;
            base[2u] = _e890.z;
        } else {
            if override_type_3_20 {
                let _e897 = base;
                let _e899 = fog[3u];
                base = (_e897 * (1f - _e899));
            } else {
                if override_type_3_21 {
                    let _e903 = base[3u];
                    let _e905 = fog[3u];
                    base[3u] = (_e903 * (1f - _e905));
                } else {
                    let _e909 = base;
                    let _e910 = fog;
                    let _e912 = fog[3u];
                    base = mix(_e909, _e910, vec4(_e912));
                }
            }
        }
    }
    if override_type_3_22 {
        let _e916 = base[3u];
        if (_e916 == 0f) {
            discard;
        }
    } else {
        if override_type_3_23 {
            let _e918 = base;
            let _e920 = base;
            if (dot(_e918.xyz, _e920.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e924 = base;
    out_color = _e924;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e21 = out_color;
    return _e21;
}
