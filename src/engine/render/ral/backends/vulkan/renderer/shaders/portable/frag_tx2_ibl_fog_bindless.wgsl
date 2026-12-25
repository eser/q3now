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
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot != 0i);
override override_type_3_5: bool = (lightmap_slot == 1i);
override override_type_3_6: bool = (lightmap_slot == 2i);
override override_type_3_7: bool = (lightmap_slot == 3i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_8: bool = (ibl_enabled != 0i);
override override_type_3_9: bool = (ibl_enabled == 1i);
@id(10) override acff: i32 = 0i;
override override_type_3_10: bool = (acff == 1i);
override override_type_3_11: bool = (acff == 2i);
override override_type_3_12: bool = (acff == 3i);
override override_type_3_13: bool = (acff == 1i);
override override_type_3_14: bool = (acff == 2i);
override override_type_3_15: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_16: bool = (discard_mode == 1i);
override override_type_3_17: bool = (discard_mode == 2i);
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

    let _e165 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e165 + 0.5f));
    let _e170 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e172 = fogType;
    let _e175 = fogType;
    return (((_e170 > 0.5f) && (_e172 >= 1i)) && (_e175 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e165 = wired_advanced_fog_enabled_u0028_();
    if !(_e165) {
        return 0f;
    }
    let _e168 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e168, 0.000001f));
    let _e173 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e173 + 0.5f));
    let _e176 = fogType_1;
    if (_e176 == 1i) {
        let _e180 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e180 <= 0f) {
            return 0f;
        }
        let _e182 = viewDepth;
        let _e185 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e182 / _e185), 0f, 1f);
    }
    let _e190 = unnamed.advancedFogColorDensity[3u];
    let _e192 = viewDepth;
    opticalDepth = (max(_e190, 0f) * _e192);
    let _e194 = fogType_1;
    if (_e194 == 2i) {
        let _e196 = opticalDepth;
        return clamp((1f - exp(-(_e196))), 0f, 1f);
    }
    let _e201 = opticalDepth;
    let _e202 = opticalDepth;
    return clamp((1f - exp(-((_e201 * _e202)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e168 = (*cosTheta);
    t = (1f - _e168);
    let _e170 = t;
    let _e171 = t;
    t2_ = (_e170 * _e171);
    let _e173 = (*roughness);
    let _e176 = (*F0_);
    Fmax = max(vec3((1f - _e173)), _e176);
    let _e178 = (*F0_);
    let _e179 = Fmax;
    let _e180 = (*F0_);
    let _e182 = t2_;
    let _e183 = t2_;
    let _e185 = t;
    return (_e178 + ((_e179 - _e180) * ((_e182 * _e183) * _e185)));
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

    let _e175 = (*hist)[1u];
    let _e176 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e175 * _e176) - 1f))));
    let _e183 = (*hist)[0u];
    raw = clamp(_e183, 0f, 1f);
    let _e185 = raw;
    let _e186 = raw;
    let _e190 = confidence;
    v = mix(1f, (_e185 * (0.35f + (0.65f * _e186))), _e190);
    let _e192 = (*tint);
    c = clamp(_e192, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e194 = c;
    let _e197 = v;
    let _e199 = c;
    let _e203 = v;
    let _e205 = c;
    let _e209 = v;
    bounce = (((((((((_e194 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e197) - (_e199 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e203) + (_e205 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e209);
    let _e211 = (*baked);
    light = dot(_e211, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e213 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e213)));
    let _e217 = weight;
    let _e219 = v;
    let _e221 = v;
    gain = (1f - (((0.72f * _e217) * _e219) * (1f - _e221)));
    let _e225 = gain;
    let _e226 = bounce;
    let _e227 = v;
    let _e230 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e226, vec3(_e227), vec3<f32>(1f, 1f, 1f)), vec3(_e230)) * _e225);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e165 = (*rgb);
    let _e168 = unnamed.worldLightParams[0u];
    boosted = (_e165 * _e168);
    let _e171 = boosted[0u];
    let _e173 = boosted[1u];
    let _e175 = boosted[2u];
    peak = max(_e171, max(_e173, _e175));
    let _e178 = peak;
    if (_e178 > 1f) {
        let _e180 = peak;
        let _e181 = boosted;
        boosted = (_e181 / vec3(_e180));
    }
    let _e184 = boosted;
    return _e184;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e166 = (*c_1);
    (*c_1) = max(_e166, vec3<f32>(0f, 0f, 0f));
    let _e168 = (*c_1);
    cutoff = (_e168 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e170 = (*c_1);
    lo = (_e170 / vec3(12.92f));
    let _e173 = (*c_1);
    hi = pow(((_e173 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e178 = hi;
    let _e179 = lo;
    let _e180 = cutoff;
    return mix(_e178, _e179, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e180));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e168 = (*role);
    let _e170 = (*role);
    let _e175 = unnamed.packed_indices[(_e168 / 4u)][(_e170 % 4u)];
    let _e178 = (*role);
    let _e180 = (*role);
    let _e185 = unnamed.packed_indices[(_e178 / 4u)][(_e180 % 4u)];
    let _e190 = (*uv);
    let _e191 = textureSample(wired_bindless_images[(_e175 & 4095u)], wired_bindless_samplers[((_e185 >> bitcast<u32>(12i)) & 255u)], _e190);
    c_2 = _e191;
    let _e192 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e192))) == 0i) {
        let _e197 = c_2;
        param = _e197.xyz;
        let _e199 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e199.x;
        c_2[1u] = _e199.y;
        c_2[2u] = _e199.z;
    }
    let _e206 = (*slot);
    if (lightmap_slot == (_e206 + 1i)) {
        let _e209 = c_2;
        param_1 = _e209.xyz;
        let _e211 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e211.x;
        c_2[1u] = _e211.y;
        c_2[2u] = _e211.z;
    }
    let _e218 = c_2;
    return _e218;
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

    let _e230 = (*lower);
    lo_1 = _e230.xyz;
    let _e232 = (*upper);
    hi_1 = _e232.xyz;
    let _e234 = (*ray);
    let _e237 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e234)) / max(abs(_e237), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e241 = lo_1;
    let _e242 = (*eye);
    let _e244 = inv;
    a = ((_e241 - _e242) * _e244);
    let _e246 = hi_1;
    let _e247 = (*eye);
    let _e249 = inv;
    b = ((_e246 - _e247) * _e249);
    let _e251 = a;
    let _e252 = b;
    nearT = min(_e251, _e252);
    let _e254 = a;
    let _e255 = b;
    farT = max(_e254, _e255);
    let _e258 = nearT[0u];
    let _e260 = nearT[1u];
    let _e262 = nearT[2u];
    enter = max(0f, max(_e258, max(_e260, _e262)));
    let _e267 = farT[0u];
    let _e269 = farT[1u];
    let _e271 = farT[2u];
    leave = min(1f, min(_e267, min(_e269, _e271)));
    let _e275 = leave;
    let _e276 = enter;
    if (_e275 <= _e276) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e279 = (*lower)[3u];
    let _e281 = scale;
    p = floor((vec4(_e279) / _e281));
    let _e285 = (*upper)[3u];
    let _e287 = scale;
    q = floor((vec4(_e285) / _e287));
    let _e290 = p;
    let _e291 = p;
    p = ((_e290 - (floor((_e291 / vec4(64f))) * 64f)) / vec4(63f));
    let _e299 = q;
    let _e300 = q;
    q = ((_e299 - (floor((_e300 / vec4(64f))) * 64f)) / vec4(63f));
    let _e308 = hi_1;
    let _e309 = lo_1;
    extent = ((_e308 - _e309) + vec3<f32>(0f, 0f, 128f));
    let _e312 = lo_1;
    let _e313 = p;
    let _e315 = extent;
    lightA = (_e312 + (_e313.xyz * _e315));
    let _e318 = lo_1;
    let _e319 = q;
    let _e321 = extent;
    lightB = (_e318 + (_e319.xyz * _e321));
    let _e325 = hi_1[2u];
    let _e327 = lo_1[2u];
    edge = max(0.001f, min(28f, ((_e325 - _e327) * 0.4f)));
    let _e332 = (*ray);
    distanceToSurface = max(length(_e332), 0.0001f);
    let _e335 = (*ray);
    let _e336 = distanceToSurface;
    direction = (_e335 / vec3(_e336));
    let _e339 = leave;
    let _e340 = enter;
    strideT = ((_e339 - _e340) * 0.25f);
    let _e343 = distanceToSurface;
    let _e344 = strideT;
    let _e346 = (*extinction);
    stepStops = ((_e343 * _e344) * _e346);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e348 = lo_1;
    let _e349 = (*lamp);
    let _e352 = (*lamp)[3u];
    gridLo = max(_e348, (_e349.xyz - vec3(_e352)));
    let _e356 = hi_1;
    let _e357 = (*lamp);
    let _e360 = (*lamp)[3u];
    gridHi = min(_e356, (_e357.xyz + vec3(_e360)));
    let _e364 = gridHi;
    let _e365 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e364 - _e365), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e369 = i;
        if (_e369 < 4i) {
            let _e371 = (*eye);
            let _e372 = (*ray);
            let _e373 = enter;
            let _e374 = i;
            let _e377 = strideT;
            pos = (_e371 + (_e372 * (_e373 + ((f32(_e374) + 0.5f) * _e377))));
            let _e383 = hi_1[2u];
            let _e385 = pos[2u];
            height = max((_e383 - _e385), 0f);
            let _e388 = pos;
            fold = sin(dot(_e388, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e391 = fold;
            let _e392 = pos;
            let _e394 = fold;
            strata = (_e391 * sin((dot(_e392, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e394)));
            let _e398 = height;
            let _e399 = strata;
            layer = max(0f, (_e398 * (1f + (0.32f * _e399))));
            let _e404 = edge;
            let _e405 = layer;
            let _e407 = height;
            let _e413 = strata;
            density = ((smoothstep(0f, _e404, _e405) * (0.78f + (0.42f * min((_e407 / 64f), 1f)))) * (1f + (0.22f * _e413)));
            let _e417 = transmission;
            let _e418 = stepStops;
            let _e420 = density;
            nextT = (_e417 * exp2((-(_e418) * _e420)));
            let _e424 = lightA;
            let _e425 = pos;
            da = (_e424 - _e425);
            let _e427 = lightB;
            let _e428 = pos;
            db = (_e427 - _e428);
            let _e430 = da;
            let _e431 = da;
            fallA = (16384f / (16384f + dot(_e430, _e431)));
            let _e435 = db;
            let _e436 = db;
            fallB = (16384f / (16384f + dot(_e435, _e436)));
            let _e441 = p[3u];
            let _e442 = fallA;
            let _e444 = direction;
            let _e445 = da;
            let _e448 = fallA;
            let _e455 = q[3u];
            let _e456 = fallB;
            let _e458 = direction;
            let _e459 = db;
            let _e462 = fallB;
            direct = (((_e441 * _e442) * (1f + (((0.65f * dot(_e444, _e445)) * sqrt(_e448)) / 128f))) + ((_e455 * _e456) * (1f + (((0.65f * dot(_e458, _e459)) * sqrt(_e462)) / 128f))));
            let _e470 = p[3u];
            let _e472 = q[3u];
            let _e476 = direct;
            source = ((1f - (0.12f * max(_e470, _e472))) + (1.1f * _e476));
            let _e479 = transmission;
            let _e480 = nextT;
            let _e482 = source;
            let _e484 = scatter;
            scatter = (_e484 + ((_e479 - _e480) * _e482));
            let _e486 = (*lamp);
            let _e488 = pos;
            toLamp = (_e486.xyz - _e488);
            let _e490 = toLamp;
            let _e491 = toLamp;
            d2_ = dot(_e490, _e491);
            let _e494 = (*lamp)[3u];
            let _e495 = (_e494 > 0f);
            phi_687_ = _e495;
            if _e495 {
                let _e496 = d2_;
                let _e498 = (*lamp)[3u];
                let _e500 = (*lamp)[3u];
                phi_687_ = (_e496 < (_e498 * _e500));
            }
            let _e504 = phi_687_;
            if _e504 {
                let _e505 = pos;
                let _e506 = gridLo;
                let _e508 = gridScale;
                uv_1 = clamp((((_e505 - _e506) * _e508) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e512 = uv_1;
                cell = min(floor(_e512), vec3<f32>(6f, 6f, 1f));
                let _e515 = uv_1;
                let _e516 = cell;
                w = (_e515 - _e516);
                let _e519 = cell[0u];
                x = i32(_e519);
                let _e521 = x;
                if (_e521 < 4i) {
                    let _e523 = x;
                    let _e526 = (*maskA)[(_e523 & 3i)];
                    local = _e526;
                } else {
                    let _e527 = x;
                    let _e530 = (*maskB)[(_e527 & 3i)];
                    local = _e530;
                }
                let _e531 = local;
                a0_ = _e531;
                let _e532 = x;
                if (_e532 < 3i) {
                    let _e534 = x;
                    let _e538 = (*maskA)[((_e534 + 1i) & 3i)];
                    local_1 = _e538;
                } else {
                    let _e539 = x;
                    let _e543 = (*maskB)[((_e539 + 1i) & 3i)];
                    local_1 = _e543;
                }
                let _e544 = local_1;
                a1_ = _e544;
                let _e545 = a0_;
                let _e546 = a1_;
                let _e547 = a0_;
                let _e548 = a1_;
                let _e551 = cell[1u];
                let _e554 = cell[2u];
                packedBits = ((vec4<f32>(_e545, _e546, _e547, _e548) * exp2((-(_e551) - (8f * _e554)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e560 = packedBits;
                bits = floor(_e560);
                let _e562 = bits;
                shifted = floor((_e562 * 0.5f));
                let _e565 = bits;
                let _e566 = shifted;
                let _e569 = shifted;
                let _e570 = shifted;
                let _e576 = w[1u];
                vis = mix((_e565 - (_e566 * 2f)), (_e569 - (floor((_e570 * 0.5f)) * 2f)), vec4(_e576));
                let _e579 = vis;
                let _e581 = vis;
                let _e584 = w[0u];
                slices = mix(_e579.xz, _e581.yw, vec2(_e584));
                let _e588 = slices[0u];
                let _e590 = slices[1u];
                let _e592 = w[2u];
                visibility = mix(_e588, _e590, _e592);
                let _e594 = d2_;
                let _e596 = (*lamp)[3u];
                let _e598 = (*lamp)[3u];
                radial = (1f - (_e594 / (_e596 * _e598)));
                let _e602 = direction;
                let _e603 = toLamp;
                let _e605 = d2_;
                mu = (dot(_e602, _e603) / sqrt((_e605 + 64f)));
                let _e609 = mu;
                denom = (1.2025f - (0.9f * _e609));
                let _e612 = denom;
                let _e613 = denom;
                phase = (0.7975f / (_e612 * sqrt(_e613)));
                let _e617 = transmission;
                let _e618 = nextT;
                let _e620 = visibility;
                let _e622 = radial;
                let _e624 = radial;
                let _e626 = phase;
                let _e628 = shaft;
                shaft = (_e628 + (((((_e617 - _e618) * _e620) * _e622) * _e624) * _e626));
            }
            let _e630 = nextT;
            transmission = _e630;
            continue;
        } else {
            break;
        }
        continuing {
            let _e631 = i;
            i = (_e631 + 1i);
        }
    }
    let _e633 = transmission;
    let _e634 = scatter;
    let _e635 = shaft;
    return vec3<f32>(_e633, _e634, _e635);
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
    var sampledColor0_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var sampledColor1_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var sampledColor2_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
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
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var upward: f32;
    var snowCoverage: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_20: vec3<f32>;
    var param_21: vec3<f32>;
    var param_22: vec2<f32>;
    var param_23: f32;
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
    var param_24: f32;
    var param_25: vec3<f32>;
    var param_26: f32;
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
    var phi_1187_: bool;
    var phi_1289_: bool;

    let _e235 = unnamed.fogEyeT[3u];
    if (_e235 > 0f) {
        let _e237 = fog_tex_coord_1;
        let _e239 = unnamed.fogEyeT;
        let _e243 = unnamed.fogEyeT;
        param_2 = _e243.xyz;
        param_3 = (_e237 - _e239.xyz);
        let _e246 = unnamed.fogDistanceVector;
        param_4 = _e246;
        let _e248 = unnamed.fogDepthVector;
        param_5 = _e248;
        let _e251 = unnamed.fogEyeT[3u];
        param_6 = _e251;
        let _e253 = unnamed.fogLamp;
        param_7 = _e253;
        let _e255 = unnamed.fogMaskA;
        param_8 = _e255;
        let _e257 = unnamed.fogMaskB;
        param_9 = _e257;
        let _e258 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_2), (&param_3), (&param_4), (&param_5), (&param_6), (&param_7), (&param_8), (&param_9));
        transfer = _e258;
        let _e260 = transfer[0u];
        opacity = (1f - _e260);
        let _e263 = unnamed.fogColor;
        let _e266 = transfer[1u];
        let _e269 = unnamed.fogRgb;
        let _e272 = transfer[2u];
        let _e275 = opacity;
        let _e278 = (((_e263.xyz * _e266) + (_e269.xyz * _e272)) / vec3(max(_e275, 0.000001f)));
        let _e279 = opacity;
        let _e282 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e278.x, _e278.y, _e278.z, (_e279 * _e282));
    } else {
        let _e291 = unnamed.packed_indices[0i][3u];
        let _e297 = unnamed.packed_indices[0i][3u];
        let _e302 = fog_tex_coord_1;
        let _e304 = textureSample(wired_bindless_images[(_e291 & 4095u)], wired_bindless_samplers[((_e297 >> bitcast<u32>(12i)) & 255u)], _e302.xy);
        let _e306 = unnamed.fogColor;
        fog = (_e304 * _e306);
    }
    let _e308 = frag_color0In_1;
    param_10 = _e308.xyz;
    let _e310 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e312 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e310.x, _e310.y, _e310.z, _e312);
    param_11 = 0u;
    let _e317 = frag_tex_coord0_1;
    param_12 = _e317;
    param_13 = 0i;
    let _e318 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e318;
    param_14 = 1u;
    let _e319 = frag_tex_coord1_1;
    param_15 = _e319;
    param_16 = 1i;
    let _e320 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e320;
    param_17 = 2u;
    let _e321 = frag_tex_coord2_1;
    param_18 = _e321;
    param_19 = 2i;
    let _e322 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor2_ = _e322;
    if override_type_3_ {
        let _e323 = sampledColor1_;
        local_2 = _e323.xyz;
    } else {
        let _e325 = sampledColor0_;
        local_2 = _e325.xyz;
    }
    let _e327 = local_2;
    materialAlbedo = _e327;
    let _e328 = sampledColor0_;
    let _e329 = frag_color0_;
    color0_ = (_e328 * _e329);
    if override_type_3_1 {
        let _e331 = sampledColor1_;
        color1_ = _e331;
        let _e332 = sampledColor2_;
        color2_ = _e332;
        let _e333 = color0_;
        let _e335 = color1_;
        let _e338 = color2_;
        let _e340 = ((_e333.xyz + _e335.xyz) + _e338.xyz);
        let _e342 = color0_[3u];
        let _e344 = color1_[3u];
        let _e347 = color2_[3u];
        base = vec4<f32>(_e340.x, _e340.y, _e340.z, ((_e342 * _e344) * _e347));
    } else {
        if override_type_3_2 {
            let _e353 = sampledColor1_;
            let _e354 = frag_color0_;
            color1_1 = (_e353 * _e354);
            let _e356 = sampledColor2_;
            let _e357 = frag_color0_;
            color2_1 = (_e356 * _e357);
            let _e359 = color0_;
            let _e361 = color1_1;
            let _e364 = color2_1;
            let _e366 = ((_e359.xyz + _e361.xyz) + _e364.xyz);
            let _e368 = color0_[3u];
            let _e370 = color1_1[3u];
            let _e373 = color2_1[3u];
            base = vec4<f32>(_e366.x, _e366.y, _e366.z, ((_e368 * _e370) * _e373));
        } else {
            let _e379 = sampledColor1_;
            color1_2 = _e379;
            let _e380 = sampledColor2_;
            color2_2 = _e380;
            let _e381 = color0_;
            let _e383 = color1_2;
            let _e386 = color2_2;
            let _e388 = ((_e381.xyz * _e383.xyz) * _e386.xyz);
            base[0u] = _e388.x;
            base[1u] = _e388.y;
            base[2u] = _e388.z;
            let _e396 = color0_[3u];
            let _e398 = color1_2[3u];
            let _e401 = color2_2[3u];
            base[3u] = ((_e396 * _e398) * _e401);
        }
    }
    phi_1187_ = override_type_3_3;
    if override_type_3_3 {
        let _e405 = unnamed.worldLightParams;
        phi_1187_ = any((_e405.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e410 = phi_1187_;
    if _e410 {
        let _e413 = unnamed.worldLightParams[1u];
        wetness = clamp(_e413, 0f, 1f);
        let _e417 = unnamed.worldLightParams[2u];
        frost = clamp(_e417, 0f, 1f);
        let _e419 = base;
        luminance = dot(_e419.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e422 = wetness;
        let _e424 = base;
        let _e426 = (_e424.xyz * mix(1f, 0.82f, _e422));
        base[0u] = _e426.x;
        base[1u] = _e426.y;
        base[2u] = _e426.z;
        let _e433 = base;
        let _e435 = luminance;
        let _e437 = luminance;
        let _e439 = luminance;
        let _e441 = frost;
        let _e444 = mix(_e433.xyz, vec3<f32>((_e435 * 0.88f), (_e437 * 0.94f), _e439), vec3((_e441 * 0.55f)));
        base[0u] = _e444.x;
        base[1u] = _e444.y;
        base[2u] = _e444.z;
        let _e451 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e451).z);
        let _e457 = unnamed.worldLightParams[3u];
        let _e459 = upward;
        snowCoverage = (clamp(_e457, 0f, 1f) * _e459);
        let _e461 = base;
        let _e463 = snowCoverage;
        let _e466 = mix(_e461.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e463 * 0.82f)));
        base[0u] = _e466.x;
        base[1u] = _e466.y;
        base[2u] = _e466.z;
    }
    let _e475 = unnamed.materialFactors[0u];
    if (_e475 >= 0f) {
        let _e478 = unnamed.materialBaseColor;
        let _e479 = base;
        base = (_e479 * _e478);
    }
    let _e484 = unnamed.packed_indices[2i][3u];
    let _e486 = ((_e484 != 0u) && override_type_3_4);
    phi_1289_ = _e486;
    if _e486 {
        let _e487 = textureDimensions(gtaoMap, 0i);
        phi_1289_ = (vec2<i32>(_e487).x > 8i);
    }
    let _e492 = phi_1289_;
    if _e492 {
        let _e493 = sampledColor0_;
        tint_1 = _e493.xyz;
        if override_type_3_5 {
            let _e495 = sampledColor1_;
            tint_1 = _e495.xyz;
        }
        let _e497 = sampledColor0_;
        baked_1 = _e497.xyz;
        if override_type_3_6 {
            let _e499 = sampledColor1_;
            baked_1 = _e499.xyz;
        }
        if override_type_3_7 {
            let _e501 = sampledColor2_;
            baked_1 = _e501.xyz;
        }
        let _e503 = gl_FragCoord_1;
        let _e506 = textureLoad(gtaoMap, vec2<i32>(_e503.xy), 0i);
        let _e507 = tint_1;
        param_20 = _e507;
        let _e508 = baked_1;
        param_21 = _e508;
        param_22 = _e506.xy;
        let _e511 = gl_FragCoord_1[3u];
        param_23 = _e511;
        let _e512 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_20), (&param_21), (&param_22), (&param_23));
        let _e513 = base;
        let _e515 = (_e513.xyz * _e512);
        base[0u] = _e515.x;
        base[1u] = _e515.y;
        base[2u] = _e515.z;
    }
    let _e522 = color0_;
    let _e525 = unnamed.emissionRadiance;
    let _e528 = base;
    let _e530 = (_e528.xyz + (_e522.xyz * _e525.xyz));
    base[0u] = _e530.x;
    base[1u] = _e530.y;
    base[2u] = _e530.z;
    if override_type_3_8 {
        if override_type_3_9 {
            let _e540 = unnamed.packed_indices[2i][0u];
            let _e546 = unnamed.packed_indices[2i][0u];
            let _e551 = frag_tex_coord0_1;
            let _e552 = textureSample(wired_bindless_images[(_e540 & 4095u)], wired_bindless_samplers[((_e546 >> bitcast<u32>(12i)) & 255u)], _e551);
            local_3 = _e552.xyz;
        } else {
            local_3 = vec3<f32>(1f, 1f, 1f);
        }
        let _e554 = local_3;
        orm = _e554;
        let _e556 = orm[0u];
        let _e559 = unnamed.materialFactors[2u];
        ao = mix(1f, _e556, clamp(_e559, 0f, 1f));
        let _e563 = orm[1u];
        let _e566 = unnamed.materialFactors[1u];
        let _e570 = unnamed.worldLightParams[1u];
        let _e575 = unnamed.worldLightParams[2u];
        let _e580 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e563 * _e566) - (0.35f * _e570)) + (0.3f * _e575)) + (0.4f * _e580)), 0.04f, 1f);
        let _e585 = orm[2u];
        let _e588 = unnamed.materialFactors[0u];
        metalness = clamp((_e585 * _e588), 0f, 1f);
        let _e591 = ibl_N_1;
        ibl_n = normalize(_e591);
        let _e593 = ibl_V_1;
        ibl_v = normalize(_e593);
        let _e595 = materialAlbedo;
        let _e597 = unnamed.materialBaseColor;
        let _e600 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e595 * _e597.xyz), vec3(_e600));
        let _e603 = ibl_n;
        let _e604 = ibl_v;
        NdotV = max(dot(_e603, _e604), 0f);
        let _e607 = NdotV;
        param_24 = _e607;
        let _e608 = F0_1;
        param_25 = _e608;
        let _e609 = roughness_1;
        param_26 = _e609;
        let _e610 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_24), (&param_25), (&param_26));
        F_amb = _e610;
        let _e611 = ibl_v;
        let _e613 = ibl_n;
        R = reflect(-(_e611), _e613);
        let _e617 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e617, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e619 = environmentBlend;
        if (_e619 < 1f) {
            let _e621 = R;
            let _e622 = roughness_1;
            let _e623 = textureNumLevels(previousRadianceCube);
            let _e628 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e621, (_e622 * f32((i32(_e623) - 1i))));
            previousPrefiltered = _e628.xyz;
        }
        let _e630 = previousPrefiltered;
        prefiltered = _e630;
        let _e631 = environmentBlend;
        if (_e631 > 0f) {
            let _e633 = R;
            let _e634 = roughness_1;
            let _e635 = textureNumLevels(radianceCube);
            let _e640 = textureSampleLevel(radianceCube, radianceCube_sampler, _e633, (_e634 * f32((i32(_e635) - 1i))));
            currentPrefiltered = _e640.xyz;
            let _e642 = environmentBlend;
            if (_e642 == 1f) {
                let _e644 = currentPrefiltered;
                local_4 = _e644;
            } else {
                let _e645 = previousPrefiltered;
                let _e646 = currentPrefiltered;
                let _e647 = environmentBlend;
                local_4 = mix(_e645, _e646, vec3(_e647));
            }
            let _e650 = local_4;
            prefiltered = _e650;
        }
        let _e651 = NdotV;
        let _e652 = roughness_1;
        let _e654 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e651, _e652), 0f);
        envBRDF = _e654.xy;
        let _e656 = prefiltered;
        let _e657 = F_amb;
        let _e659 = envBRDF[0u];
        let _e662 = envBRDF[1u];
        let _e666 = ao;
        specularIBL = ((_e656 * ((_e657 * _e659) + vec3(_e662))) * _e666);
        let _e668 = gl_FragCoord_1;
        let _e670 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e668.xy / vec2<f32>(vec2<i32>(_e670)));
        let _e677 = unnamed.packed_indices[2i][3u];
        if (_e677 != 0u) {
            let _e679 = gtaoUV;
            let _e680 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e679, 0f);
            local_5 = _e680.x;
        } else {
            local_5 = 1f;
        }
        let _e682 = local_5;
        gtao_vis = _e682;
        let _e683 = gtao_vis;
        let _e684 = specularIBL;
        specularIBL = (_e684 * _e683);
        let _e686 = specularIBL;
        let _e687 = base;
        let _e689 = (_e687.xyz + _e686);
        base[0u] = _e689.x;
        base[1u] = _e689.y;
        base[2u] = _e689.z;
    }
    let _e696 = wired_advanced_fog_enabled_u0028_();
    if _e696 {
        let _e697 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e697;
        if override_type_3_10 {
            let _e698 = fogAmount;
            let _e700 = base;
            let _e702 = (_e700.xyz * (1f - _e698));
            base[0u] = _e702.x;
            base[1u] = _e702.y;
            base[2u] = _e702.z;
        } else {
            if override_type_3_11 {
                let _e709 = fogAmount;
                let _e711 = base;
                base = (_e711 * (1f - _e709));
            } else {
                if override_type_3_12 {
                    let _e713 = fogAmount;
                    let _e716 = base[3u];
                    base[3u] = (_e716 * (1f - _e713));
                } else {
                    let _e719 = base;
                    let _e722 = unnamed.advancedFogColorDensity;
                    let _e724 = fogAmount;
                    let _e726 = mix(_e719.xyz, _e722.xyz, vec3(_e724));
                    base[0u] = _e726.x;
                    base[1u] = _e726.y;
                    base[2u] = _e726.z;
                }
            }
        }
    } else {
        if override_type_3_13 {
            let _e733 = base;
            let _e736 = fog[3u];
            let _e738 = (_e733.xyz * (1f - _e736));
            base[0u] = _e738.x;
            base[1u] = _e738.y;
            base[2u] = _e738.z;
        } else {
            if override_type_3_14 {
                let _e745 = base;
                let _e747 = fog[3u];
                base = (_e745 * (1f - _e747));
            } else {
                if override_type_3_15 {
                    let _e751 = base[3u];
                    let _e753 = fog[3u];
                    base[3u] = (_e751 * (1f - _e753));
                } else {
                    let _e757 = base;
                    let _e758 = fog;
                    let _e760 = fog[3u];
                    base = mix(_e757, _e758, vec4(_e760));
                }
            }
        }
    }
    if override_type_3_16 {
        let _e764 = base[3u];
        if (_e764 == 0f) {
            discard;
        }
    } else {
        if override_type_3_17 {
            let _e766 = base;
            let _e768 = base;
            if (dot(_e766.xyz, _e768.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e772 = base;
    out_color = _e772;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e17 = out_color;
    return _e17;
}
